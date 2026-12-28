// The power button opens the system menu (top right) straight at its Power Off section
// (Suspend, Restart, Power Off, Log Out), with a Lock item added at the top. Locking turns the
// screen off after a few seconds while media keeps playing, which suspending would stop.
//
// The section is reached through GNOME Shell internals (the quick settings' _system indicator),
// so a GNOME update may move it; the button then opens the system menu alone.
//
// The power key never reaches GNOME's shortcuts (a custom shortcut on XF86PowerOff does
// nothing), so the extension reads the button's input device itself. The surface profile's
// post-stow.sh adds a udev rule that names it /dev/input/power-button and lets the logged-in
// user read it. Without that device the extension does nothing. GNOME must also leave the
// button alone: the gnome profile's dconf.ini sets power-button-action to 'nothing'.
import Gio from 'gi://Gio';
import GioUnix from 'gi://GioUnix';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as SystemActions from 'resource:///org/gnome/shell/misc/systemActions.js';

const DEVICE = '/dev/input/power-button';
// struct input_event on 64-bit: a 16-byte timeval, then u16 type, u16 code, s32 value.
const EVENT_SIZE = 24;
const EV_KEY = 1;
const KEY_POWER = 116;
const KEY_DOWN = 1;

export default class PowerMenu extends Extension {
    enable() {
        let file;
        try {
            file = Gio.File.new_for_path(DEVICE).read(null);
        } catch (e) {
            console.warn(`${this.uuid}: cannot read ${DEVICE}, so the power button is not handled: ${e.message}`);
            return;
        }
        // A pollable stream on the same descriptor, so reads wait on the main loop rather than
        // blocking a worker thread, and cancelling in disable() takes effect at once.
        const stream = new GioUnix.InputStream({fd: file.get_fd(), close_fd: false});
        this._cancellable = new Gio.Cancellable();
        this._read(file, stream, this._cancellable);
    }

    // Reads until cancelled, then closes the device. GNOME disables the extension on the lock
    // screen, so this runs again after each unlock.
    _read(file, stream, cancellable) {
        stream.read_bytes_async(EVENT_SIZE * 16, GLib.PRIORITY_DEFAULT, cancellable, (_s, result) => {
            let bytes;
            try {
                bytes = stream.read_bytes_finish(result);
            } catch (e) {
                if (!e.matches(Gio.IOErrorEnum, Gio.IOErrorEnum.CANCELLED))
                    console.warn(`${this.uuid}: stopped reading ${DEVICE}: ${e.message}`);
                file.close(null);
                return;
            }
            if (bytes.get_size() === 0) { // the device went away
                file.close(null);
                return;
            }

            const data = bytes.toArray();
            const view = new DataView(data.buffer, data.byteOffset, data.byteLength);
            for (let off = 0; off + EVENT_SIZE <= data.byteLength; off += EVENT_SIZE) {
                if (view.getUint16(off + 16, true) === EV_KEY &&
                    view.getUint16(off + 18, true) === KEY_POWER &&
                    view.getInt32(off + 20, true) === KEY_DOWN)
                    this._toggleMenu();
            }
            this._read(file, stream, cancellable);
        });
    }

    _toggleMenu() {
        const quickSettings = Main.panel.statusArea.quickSettings;
        if (!quickSettings)
            return;
        if (quickSettings.menu.isOpen) {
            quickSettings.menu.close();
            return;
        }
        quickSettings.menu.open();

        // The Power Off section, as its button in the system row would open it.
        const powerMenu = quickSettings._system?._systemItem?.menu;
        if (!powerMenu)
            return;
        this._addLockItem(powerMenu);
        powerMenu.open();
    }

    // Added on the first press rather than in enable(), because the quick settings build their
    // indicators asynchronously and may not have one yet when the extension starts.
    _addLockItem(powerMenu) {
        if (this._lockItem)
            return;
        const systemActions = SystemActions.getDefault();
        this._lockItem = powerMenu.addAction('Lock', () => {
            Main.panel.closeQuickSettings();
            systemActions.activateLockScreen();
        });
        // addAction appends; move it above Suspend (just below the section's header).
        powerMenu.moveMenuItem(this._lockItem, 0);
        systemActions.bind_property('can-lock-screen', this._lockItem, 'visible',
            GObject.BindingFlags.SYNC_CREATE);
    }

    disable() {
        this._cancellable?.cancel();
        this._cancellable = null;
        this._lockItem?.destroy();
        this._lockItem = null;
    }
}
