// The power button opens the system menu (top right) straight at its Power Off section, made
// one list: Lock, Log Out, Suspend, Hibernate, Power Off, Restart. Locking turns the screen off
// after a few seconds while media keeps playing, which suspending would stop.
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
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import * as SystemActions from 'resource:///org/gnome/shell/misc/systemActions.js';

const DEVICE = '/dev/input/power-button';
// struct input_event on 64-bit: a 16-byte timeval, then u16 type, u16 code, s32 value.
const EVENT_SIZE = 24;
const EV_KEY = 1;
const KEY_POWER = 116;
const KEY_DOWN = 1;

export default class PowerMenu extends Extension {
    enable() {
        this._setUpMenu();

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

    // The quick settings build their indicators asynchronously, so at login the system row may
    // not exist yet when the extension starts: retry for a few seconds.
    _setUpMenu(attempt = 0) {
        const powerMenu = Main.panel.statusArea.quickSettings?._system?._systemItem?.menu;
        if (!powerMenu) {
            if (attempt < 50) {
                this._setUpTimeout = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 100, () => {
                    this._setUpTimeout = 0;
                    this._setUpMenu(attempt + 1);
                    return GLib.SOURCE_REMOVE;
                });
            }
            return;
        }
        this._arrange(powerMenu);
        this._removeLockButton(powerMenu);
    }

    // Lock is in the Power Off section now, so take its icon out of the system row, next to
    // the section's own button.
    _removeLockButton(powerMenu) {
        if (this._lockButton)
            return;
        const row = powerMenu.sourceActor.get_parent();
        const lockButton = row?.get_children()
            .find(child => child.icon_name === 'system-lock-screen-symbolic');
        if (!lockButton)
            return;
        this._lockButton = {row, button: lockButton, index: row.get_children().indexOf(lockButton)};
        row.remove_child(lockButton);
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
        this._arrange(powerMenu);
        powerMenu.open();
    }

    // Makes the section one list: Lock, Log Out, Suspend, Hibernate, Power Off, Restart (then
    // Switch User, which GNOME shows only when there is another user). GNOME has no Lock or
    // Hibernate in it, and keeps Log Out below a separator.
    //
    // Done on the first press rather than in enable(), because the quick settings build their
    // indicators asynchronously and may not have one yet when the extension starts.
    _arrange(powerMenu) {
        if (this._powerMenu)
            return;
        // GNOME's own items, in the order it adds them.
        const [suspend, restart, powerOff, logOut, switchUser] = powerMenu.sourceActor._items ?? [];
        if (!switchUser) {
            console.warn(`${this.uuid}: the Power Off section has changed; leaving it as it is`);
            return;
        }
        this._powerMenu = powerMenu;
        this._originalOrder = powerMenu._getMenuItems();

        const systemActions = SystemActions.getDefault();
        const lock = powerMenu.addAction('Lock', () => {
            Main.panel.closeQuickSettings();
            systemActions.activateLockScreen();
        });
        systemActions.bind_property('can-lock-screen', lock, 'visible',
            GObject.BindingFlags.SYNC_CREATE);

        // Through logind, as GNOME suspends; gsd-power locks the screen first, as it does then.
        const hibernate = powerMenu.addAction('Hibernate', () => {
            Main.panel.closeQuickSettings();
            this._logind('Hibernate', new GLib.Variant('(b)', [true]));
        });
        hibernate.visible = false;
        this._logind('CanHibernate', null, reply => {
            hibernate.visible = reply.deepUnpack()[0] === 'yes';
        });
        this._addedItems = [lock, hibernate];

        [lock, logOut, suspend, hibernate, powerOff, restart, switchUser]
            .forEach((item, position) => powerMenu.moveMenuItem(item, position));
        this._separators = this._originalOrder.filter(item => item instanceof PopupMenu.PopupSeparatorMenuItem);
        this._separators.forEach(item => item.hide());
    }

    _logind(method, params, onReply) {
        Gio.DBus.system.call('org.freedesktop.login1', '/org/freedesktop/login1',
            'org.freedesktop.login1.Manager', method, params, null, Gio.DBusCallFlags.NONE, -1,
            null, (connection, result) => {
                try {
                    const reply = connection.call_finish(result);
                    onReply?.(reply);
                } catch (e) {
                    console.warn(`${this.uuid}: logind ${method} failed: ${e.message}`);
                }
            });
    }

    disable() {
        this._cancellable?.cancel();
        this._cancellable = null;

        if (this._setUpTimeout) {
            GLib.source_remove(this._setUpTimeout);
            this._setUpTimeout = 0;
        }
        if (this._lockButton) {
            const {row, button, index} = this._lockButton;
            row.insert_child_at_index(button, index);
            this._lockButton = null;
        }

        // Give GNOME its section back as it was.
        this._addedItems?.forEach(item => item.destroy());
        this._separators?.forEach(item => item.show());
        this._originalOrder?.forEach((item, position) => this._powerMenu.moveMenuItem(item, position));
        this._addedItems = this._separators = this._originalOrder = this._powerMenu = null;
    }
}
