// Super+Q quits the focused app: every one of its windows is asked to close, as Quit in the
// dock's right-click menu does. Alt+F4 still closes just the focused window.
//
// The shortcut is grabbed directly rather than through a GSettings schema, so the extension
// needs no compiled schema and works straight from its stowed folder.
import Meta from 'gi://Meta';
import Shell from 'gi://Shell';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';

const ACCELERATOR = '<Super>q';

export default class QuitApp extends Extension {
    enable() {
        this._action = global.display.grab_accelerator(ACCELERATOR, Meta.KeyBindingFlags.NONE);
        if (this._action === Meta.KeyBindingAction.NONE) {
            console.warn(`${this.uuid}: could not grab ${ACCELERATOR}; is it bound elsewhere?`);
            return;
        }
        // Only on the desktop: not in the overview, lock screen or a modal dialog.
        Main.wm.allowKeybinding(
            Meta.external_binding_name_for_action(this._action), Shell.ActionMode.NORMAL);

        this._handler = global.display.connect('accelerator-activated', (_display, action) => {
            if (action !== this._action)
                return;
            Shell.WindowTracker.get_default().focus_app?.request_quit();
        });
    }

    disable() {
        if (this._handler) {
            global.display.disconnect(this._handler);
            this._handler = null;
        }
        if (this._action && this._action !== Meta.KeyBindingAction.NONE) {
            Main.wm.allowKeybinding(
                Meta.external_binding_name_for_action(this._action), Shell.ActionMode.NONE);
            global.display.ungrab_accelerator(this._action);
        }
        this._action = null;
    }
}
