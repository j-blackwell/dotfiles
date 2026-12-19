// Keep the close button on overview window previews visible at all times. GNOME shows it only
// while the pointer hovers the preview, which a touchscreen never does.
import {Extension, InjectionManager} from 'resource:///org/gnome/shell/extensions/extension.js';
import {WindowPreview} from 'resource:///org/gnome/shell/ui/windowPreview.js';

// Show the button unless the preview is being dragged, has its overlay switched off (e.g. while
// the overview animates) or holds a window that cannot be closed.
function pinCloseButton(preview) {
    const button = preview._closeButton;
    button.remove_transition('opacity');
    if (preview.overlayEnabled && !preview.inDrag && preview._windowCanClose()) {
        button.opacity = 255;
        button.show();
    } else {
        button.hide();
    }
}

export default class OverviewCloseButtons extends Extension {
    enable() {
        this._injections = new InjectionManager();
        const proto = WindowPreview.prototype;

        this._injections.overrideMethod(proto, '_init', original => function (...args) {
            original.apply(this, args);
            this.connect('notify::overlay-enabled', () => pinCloseButton(this));
            this.connect('drag-end', () => pinCloseButton(this));
            this.connect('drag-cancelled', () => pinCloseButton(this));
            pinCloseButton(this);
        });
        // Both fade the button in or out; put it straight back.
        for (const name of ['showOverlay', 'hideOverlay']) {
            this._injections.overrideMethod(proto, name, original => function (...args) {
                original.apply(this, args);
                pinCloseButton(this);
            });
        }
    }

    disable() {
        this._injections.clear();
        this._injections = null;
    }
}
