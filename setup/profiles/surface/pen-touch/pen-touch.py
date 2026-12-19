#!/usr/bin/env python3
"""Make the Surface pen act as a finger, so dragging scrolls instead of selecting.

Installed to /usr/local/bin/pen-touch and run as root by pen-touch.service. It grabs every pen
(an input device with BTN_TOOL_PEN on the screen itself), so nothing else sees its events, and
re-sends them through two virtual devices of its own per pen:

- touch mode (the default): a one-finger touchscreen. The nib down is a finger down, so every
  app scrolls on drag and long-presses for a right click. No pressure, tilt or hover cursor.
- pen mode: a copy of the pen, so it works as it does without this daemon.

Hold the side button for a second while hovering (not touching the screen) to switch mode. The
hover cursor shows in pen mode only. A short press is a right click in pen mode, as usual,
though only once the button is let go. `systemctl stop pen-touch` gives the pen back as it was.
"""

import os
import selectors
import time

import evdev
from evdev import UInput, ecodes as e

HOLD_TO_TOGGLE = 1.0  # seconds
RESCAN_EVERY = 3.0  # seconds, to pick up pens that appear later (after boot or resume)
OWN_PHYS = "pen-touch"  # marks this daemon's own virtual devices, so it never grabs them


def is_pen(dev):
    if dev.phys == OWN_PHYS:
        return False
    keys = dev.capabilities().get(e.EV_KEY, [])
    return e.BTN_TOOL_PEN in keys and e.INPUT_PROP_DIRECT in dev.input_props()


class Pen:
    def __init__(self, dev):
        self.dev = dev
        caps = dev.capabilities(absinfo=True)
        caps.pop(e.EV_SYN, None)
        info = dev.info
        # Same name and IDs as the real pen, so libwacom and GNOME treat it as that pen.
        self.pen_out = UInput(
            caps,
            name=dev.name,
            vendor=info.vendor,
            product=info.product,
            version=info.version,
            bustype=info.bustype,
            phys=OWN_PHYS,
            input_props=dev.input_props(),
        )
        absinfo = dict(caps[e.EV_ABS])
        x, y = absinfo[e.ABS_X], absinfo[e.ABS_Y]
        self.touch_out = UInput(
            {
                e.EV_KEY: [e.BTN_TOUCH],
                e.EV_ABS: [
                    (e.ABS_X, x),
                    (e.ABS_Y, y),
                    (e.ABS_MT_SLOT, evdev.AbsInfo(0, 0, 0, 0, 0, 0)),
                    (e.ABS_MT_TRACKING_ID, evdev.AbsInfo(0, 0, 65535, 0, 0, 0)),
                    (e.ABS_MT_POSITION_X, x),
                    (e.ABS_MT_POSITION_Y, y),
                ],
            },
            name=f"{dev.name} (touch mode)",
            phys=OWN_PHYS,
            input_props=[e.INPUT_PROP_DIRECT],
        )
        dev.grab()

        self.x = self.y = 0
        self.contact = False  # nib on the screen, as the pen reports it
        self.finger_down = False  # what the touchscreen has reported
        self.finger_at = None
        self.tracking_id = 0
        self.pending = []  # pen events since the last SYN_REPORT, for pen mode
        self.held_since = None  # side button press not yet passed on (or used to toggle)
        self.in_prox = {}  # BTN_TOOL_* codes the pen copy currently reports as in range

    def fileno(self):
        return self.dev.fileno()

    def close(self):
        for out in (self.pen_out, self.touch_out):
            try:
                out.close()
            except OSError:
                pass
        try:
            self.dev.close()
        except OSError:
            pass

    # --- input -----------------------------------------------------------------------------

    def handle(self, ev, touch_mode):
        if ev.type == e.EV_ABS and ev.code == e.ABS_X:
            self.x = ev.value
        elif ev.type == e.EV_ABS and ev.code == e.ABS_Y:
            self.y = ev.value
        elif ev.type == e.EV_KEY and ev.code == e.BTN_TOUCH:
            self.contact = ev.value != 0
        elif ev.type == e.EV_KEY and ev.code == e.BTN_STYLUS:
            if ev.value == 1 and not self.contact:
                self.held_since = time.monotonic()
                return  # held back: a long hold switches mode instead
            if ev.value == 0 and self.held_since is not None:
                self.held_since = None
                if not touch_mode:  # a short press: pass on the click it would have been
                    self.pen_out.write(e.EV_KEY, e.BTN_STYLUS, 1)
                    self.pen_out.syn()
                    self.pending.append(ev)
                return
        elif ev.type == e.EV_KEY and ev.code in (e.BTN_TOOL_PEN, e.BTN_TOOL_RUBBER):
            if ev.value == 0:
                self.held_since = None

        if ev.type == e.EV_SYN and ev.code == e.SYN_REPORT:
            if touch_mode:
                self.pending.clear()
                self.update_finger()
            else:
                for pe in self.pending:
                    self.pen_out.write_event(pe)
                    if pe.type == e.EV_KEY and pe.code in (e.BTN_TOOL_PEN, e.BTN_TOOL_RUBBER):
                        self.in_prox[pe.code] = pe.value != 0
                self.pending.clear()
                self.pen_out.syn()
        elif ev.type != e.EV_SYN:
            self.pending.append(ev)

    def hold_expired(self):
        return self.held_since is not None and time.monotonic() - self.held_since >= HOLD_TO_TOGGLE

    # --- output ----------------------------------------------------------------------------

    def update_finger(self):
        t = self.touch_out
        if self.contact and not self.finger_down:
            self.tracking_id = (self.tracking_id + 1) % 65536
            t.write(e.EV_ABS, e.ABS_MT_SLOT, 0)
            t.write(e.EV_ABS, e.ABS_MT_TRACKING_ID, self.tracking_id)
            self.move_finger()
            t.write(e.EV_KEY, e.BTN_TOUCH, 1)
            t.syn()
            self.finger_down = True
        elif self.contact and self.finger_at != (self.x, self.y):
            self.move_finger()
            t.syn()
        elif not self.contact and self.finger_down:
            self.lift_finger()

    def move_finger(self):
        t = self.touch_out
        t.write(e.EV_ABS, e.ABS_MT_POSITION_X, self.x)
        t.write(e.EV_ABS, e.ABS_MT_POSITION_Y, self.y)
        t.write(e.EV_ABS, e.ABS_X, self.x)
        t.write(e.EV_ABS, e.ABS_Y, self.y)
        self.finger_at = (self.x, self.y)

    def lift_finger(self):
        t = self.touch_out
        t.write(e.EV_ABS, e.ABS_MT_SLOT, 0)
        t.write(e.EV_ABS, e.ABS_MT_TRACKING_ID, -1)
        t.write(e.EV_KEY, e.BTN_TOUCH, 0)
        t.syn()
        self.finger_down = False

    def take_pen_out_of_range(self):
        """Release everything the pen copy holds, so its cursor and buttons don't stick."""
        for code in (e.BTN_TOUCH, e.BTN_STYLUS):
            self.pen_out.write(e.EV_KEY, code, 0)
        for code, near in self.in_prox.items():
            if near:
                self.pen_out.write(e.EV_KEY, code, 0)
        self.in_prox.clear()
        self.pen_out.syn()

    def enter_mode(self, touch_mode):
        if touch_mode:
            self.take_pen_out_of_range()
        elif self.finger_down:
            self.lift_finger()
        self.pending.clear()


def main():
    sel = selectors.DefaultSelector()
    pens = {}  # device path -> Pen
    touch_mode = True
    next_scan = 0.0

    while True:
        now = time.monotonic()
        if now >= next_scan:
            next_scan = now + RESCAN_EVERY
            for path in evdev.list_devices():
                if path in pens:
                    continue
                try:
                    dev = evdev.InputDevice(path)
                except OSError:
                    continue
                if not is_pen(dev):
                    dev.close()
                    continue
                try:
                    pen = Pen(dev)
                except OSError as err:
                    print(f"Can't take over {dev.name} ({path}): {err}", flush=True)
                    dev.close()
                    continue
                pens[path] = pen
                sel.register(pen, selectors.EVENT_READ, path)
                print(f"Took over {dev.name} ({path})", flush=True)

        for key, _ in sel.select(timeout=0.1):
            path = key.data
            pen = pens[path]
            try:
                for ev in pen.dev.read():
                    pen.handle(ev, touch_mode)
            except BlockingIOError:
                pass
            except OSError:  # unplugged, e.g. on suspend
                sel.unregister(pen)
                pen.close()
                del pens[path]
                print(f"Lost {path}", flush=True)

        if any(p.hold_expired() for p in pens.values()):
            touch_mode = not touch_mode
            print(f"Switched to {'touch' if touch_mode else 'pen'} mode", flush=True)
            for p in pens.values():
                p.held_since = None
                p.enter_mode(touch_mode)


if __name__ == "__main__":
    os.nice(-5)  # stay responsive while the machine is busy
    main()
