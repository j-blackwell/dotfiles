# Dotfiles

## Waybar: two bars

The main bar runs twice, once per output, both defined in
`waybar/.config/waybar/themes/mocha-power/config`:

- **ultrawide** (`"output": "!eDP-1"`): every module laid out flat in its own `modules-right`
  list, full text.
- **laptop** (`"output": "eDP-1"`): `main.json`'s `modules-right` with its hover drawers, and
  short text set by per-module overrides in the config.

Every waybar change lands on both bars. For a new or changed module:

- list it in `main.json`'s `modules-right` **and** in the ultrawide bar's flat list;
- define it once in `modules.json`, with any laptop-only difference as an override in the laptop
  bar's block;
- a module with a short form takes `--short` in the laptop override, and gets a right-click
  short/long toggle through `scripts/.local/bin/custom/waybar_short.py`: `on-click-right` ends in
  `long` in `modules.json` and `short` in the laptop override.

Done when `pkill -SIGUSR2 -x waybar` reloads cleanly and the module shows on both bars (with
both monitors connected, `pgrep -af <script>` lists one instance per bar).
