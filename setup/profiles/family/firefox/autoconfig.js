// Make Firefox run webapps.cfg at startup. Installed to /usr/lib/firefox/defaults/pref/.
pref("general.config.filename", "webapps.cfg");
pref("general.config.obscure_value", 0);
// Without this the script only gets to set preferences, not reach windows.
pref("general.config.sandbox_enabled", false);
