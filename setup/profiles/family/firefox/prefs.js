// Default Firefox preferences for every profile. Installed to
// /usr/lib/firefox/browser/defaults/preferences/: under defaults/pref/, Firefox's own firefox.js
// loads after it and overrides it.
// A default only: changing one in Firefox's settings still wins.

// On startup, reopen the windows and tabs from last time.
pref("browser.startup.page", 3);

// Tell sites the screen is a touchscreen. Without this Firefox reports the Type Cover's touchpad
// as the main pointer ((pointer: fine), (hover: hover)), so sites like iPlayer show desktop
// controls that only come up on mouse hover, never on a tap. 1 = coarse, no hover. The second
// covers every pointer, for sites that check (any-hover: hover), which the touchpad would answer.
pref("ui.primaryPointerCapabilities", 1);
pref("ui.allPointerCapabilities", 1);
// Always give pages touch events. By default Firefox only does if it finds a touchscreen when it
// starts, and the Surface's touchscreen is removed and re-added at every suspend and resume.
pref("dom.w3c_touch_events.enabled", 1);
