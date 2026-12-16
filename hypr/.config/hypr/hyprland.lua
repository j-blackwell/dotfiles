-- This file has been consolidated and simplified from ML4W into the Hyprland configuration directory.
--  _   _                  _                 _
-- | | | |_   _ _ __  _ __| | __ _ _ __   __| |
-- | |_| | | | | '_ \| '__| |/ _` | '_ \ / _` |
-- |  _  | |_| | |_) | |  | | (_| | | | | (_| |
-- |_| |_|\__, | .__/|_|  |_|\__,_|_| |_|\__,_|
--        |___/|_|
--
-- Simplified Hyprland Configuration (Stow-ready)
-- -----------------------------------------------------

-- -----------------------------------------------------
-- Monitors
-- -----------------------------------------------------
-- eDP-1 is managed dynamically below (docked/undocked handling), not declared statically here.
hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto",
	scale = "1",
})

-- -----------------------------------------------------

-- -----------------------------------------------------
-- Environment Variables
-- -----------------------------------------------------
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")
hl.env("GDK_SCALE", "1")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("XCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "Bibata-Modern-Amber")
hl.env("OZONE_PLATFORM", "wayland")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("XAUTHORITY", "$HOME/.Xauthority")
hl.env("BROWSER", "google-chrome-stable")
hl.env("EDITOR", "nvim")
hl.env("VISUAL", "nvim")

-- -----------------------------------------------------
-- Colors
-- -----------------------------------------------------
local colors = dofile(os.getenv("HOME") .. "/.local/share/matugen/hyprland-colors.lua")
local color8 = colors.on_primary_fixed
local color11 = colors.on_surface

-- -----------------------------------------------------
-- Autostart
-- -----------------------------------------------------

-- Workspace Assignments

-- -----------------------------------------------------
-- Input
-- -----------------------------------------------------

hl.curve("md3_decel", { type = "bezier", points = { { 0.05, 0.7 }, { 0.1, 1 } } })
hl.curve("md3_accel", { type = "bezier", points = { { 0.3, 0 }, { 0.8, 0.15 } } })
hl.curve("menu_decel", { type = "bezier", points = { { 0.1, 1 }, { 0, 1 } } })
hl.curve("menu_accel", { type = "bezier", points = { { 0.38, 0.04 }, { 1, 0.07 } } })
hl.animation({
	leaf = "windows",
	enabled = true,
	speed = 3,
	bezier = "md3_decel",
	style = "popin 60%",
})
hl.animation({
	leaf = "windowsIn",
	enabled = true,
	speed = 3,
	bezier = "md3_decel",
	style = "popin 60%",
})
hl.animation({
	leaf = "windowsOut",
	enabled = true,
	speed = 3,
	bezier = "md3_accel",
	style = "popin 60%",
})
hl.animation({
	leaf = "border",
	enabled = true,
	speed = 10,
	bezier = "default",
})
hl.animation({
	leaf = "fade",
	enabled = true,
	speed = 3,
	bezier = "md3_decel",
})
hl.animation({
	leaf = "layersIn",
	enabled = true,
	speed = 3,
	bezier = "menu_decel",
	style = "slide",
})
hl.animation({
	leaf = "layersOut",
	enabled = true,
	speed = 1.6,
	bezier = "menu_accel",
})
hl.animation({
	leaf = "workspaces",
	enabled = true,
	speed = 7,
	bezier = "menu_decel",
	style = "slide",
})

hl.window_rule({
	match = {
		title = "^(pavucontrol)$",
	},
	float = true,
})

hl.window_rule({
	match = {
		title = "^(blueman-manager)$",
	},
	float = true,
})

hl.window_rule({
	match = {
		title = "^(nm-connection-editor)$",
	},
	float = true,
})

hl.window_rule({
	match = {
		title = "^(qalculate-gtk)$",
	},
	float = true,
})

hl.window_rule({
	match = {
		title = "^(Picture-in-Picture)$",
	},
	float = true,
	pin = true,
	move = "69.5% 4%",
})

hl.window_rule({
	match = {
		class = "(.*waypaper.*)",
	},
	float = true,
	size = "900 700",
	center = true,
})

hl.window_rule({
	match = {
		class = ".*",
	},
	focus_on_activate = true,
})

hl.window_rule({
	match = {
		class = "^(zoom)$",
	},
	no_anim = true,
	no_shadow = true,
	float = true,
})

hl.window_rule({
	match = {
		title = "^(zoom)$",
	},
	float = true,
})

hl.window_rule({
	match = {
		title = "^(as_toolbar)$",
	},
	float = true,
})

-- Scratch call note (SUPER+N): lives on its own special workspace.
hl.window_rule({
	match = {
		class = "^(scratchnote)$",
	},
	float = true,
	size = "monitor_w*0.3 monitor_h*0.5",
	move = "monitor_w*0.35 monitor_h*0.04",
	workspace = "special:scratch",
})

local mainMod = "SUPER"

hl.bind(mainMod .. " + RETURN", hl.dsp.exec_cmd("kitty"))
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd("kitty -e yazi"))
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("pkill rofi || rofi -show drun -replace -i"))

hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.exec_cmd("hyprctl activewindow | grep pid | tr -d 'pid:' | xargs kill"))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }))
hl.bind(mainMod .. " + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + T", hl.dsp.window.resize({ x = 1200, y = 540 }))
hl.bind(mainMod .. " + T", hl.dsp.window.move({ x = 360, y = 100 }))
hl.bind(mainMod .. " + BACKSLASH", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + G", hl.dsp.group.toggle())
hl.bind(mainMod .. " + Tab", hl.dsp.group.next())

hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))

hl.bind(mainMod .. " + SHIFT + L", hl.dsp.window.resize({ x = 100, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.resize({ x = -100, y = 0, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.resize({ x = 0, y = -100, relative = true }), { repeating = true })
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.resize({ x = 0, y = 100, relative = true }), { repeating = true })

hl.bind(mainMod .. " + B", hl.dsp.exec_cmd("~/.local/bin/custom/bt-connect-speaker.sh"))
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("~/.local/bin/uv run ~/.local/bin/custom/rofi/code_project.py"))
hl.bind(
	mainMod .. " + SHIFT + S",
	hl.dsp.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/screenshot_area.py swappy")
)
hl.bind(
	mainMod .. " + CTRL + S",
	hl.dsp.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/screenshot_area.py copy")
)
hl.bind(
	mainMod .. " + SHIFT + T",
	hl.dsp.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/screenshot_text.py")
)
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/screenshot_full.py"))
-- Screen recording: SHIFT+P records a slurp selection with the mic, CTRL+P asks for the
-- audio (mic / desktop / both / none) first. Either one stops a running recording.
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("~/.local/bin/custom/screenrec.sh quick"))
hl.bind(mainMod .. " + CTRL + P", hl.dsp.exec_cmd("~/.local/bin/custom/screenrec.sh menu"))
hl.bind(
	mainMod .. " + D",
	hl.dsp.exec_cmd(
		"~/.local/bin/uv run --script ~/.local/bin/custom/rofi/specific_code_project.py ~/code/ember-data-processing"
	)
)
hl.bind(
	mainMod .. " + PERIOD",
	hl.dsp.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/emoji_picker.py")
)
hl.bind(mainMod .. " + ESCAPE", hl.dsp.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/power.py"))
hl.bind(mainMod .. " + SHIFT + D", hl.dsp.exec_cmd("~/.local/bin/custom/rofi/port_opener.sh"))
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd('sh -c "xdg-open \\"$(wl-paste)\\""'))
-- A dispatched focus change doesn't necessarily take effect before the next
-- hl.dispatch() call in the same tick, so every focus -> act step below is
-- sequenced through a short oneshot timer instead of running back-to-back.
local FOCUS_SETTLE = { timeout = 50, type = "oneshot" }

local function toggle_group_workspace()
	local windows = hl.get_workspace_windows("active")

	local any_grouped = false
	local addrs = {}
	for _, w in pairs(windows) do
		table.insert(addrs, w.address)
		if w.grouped and #w.grouped > 0 then
			any_grouped = true
		end
	end

	if any_grouped then
		-- One representative address per distinct group present
		local handled = {}
		local reps = {}
		for _, w in pairs(windows) do
			if w.grouped and #w.grouped > 0 and not handled[w.address] then
				table.insert(reps, w.address)
				for _, mate in pairs(w.grouped) do
					handled[mate] = true
				end
			end
		end

		local i = 1
		local function ungroup_next()
			if i > #reps then
				return
			end
			local addr = reps[i]
			i = i + 1
			hl.dispatch(hl.dsp.focus({ window = addr }))
			hl.timer(function()
				hl.dispatch(hl.dsp.group.toggle())
				ungroup_next()
			end, FOCUS_SETTLE)
		end
		ungroup_next()
		return
	end

	if #addrs < 2 then
		return
	end

	-- Group every window on the workspace into a single group.
	-- Merging changes the tiling layout, so a window that fails to merge on
	-- one pass can become mergeable after others have joined -- keep
	-- retrying the leftovers until a full pass makes no progress.
	hl.dispatch(hl.dsp.focus({ window = addrs[1] }))
	hl.timer(function()
		hl.dispatch(hl.dsp.group.toggle())

		local function try_merge(list, idx, retry_list, on_pass_done)
			if idx > #list then
				on_pass_done(retry_list)
				return
			end
			local addr = list[idx]
			hl.dispatch(hl.dsp.focus({ window = addr }))
			hl.timer(function()
				local dirs = { "l", "r", "u", "d" }
				local di = 1
				local function try_dir()
					if di > #dirs then
						table.insert(retry_list, addr)
						try_merge(list, idx + 1, retry_list, on_pass_done)
						return
					end
					local dir = dirs[di]
					di = di + 1
					local result = hl.dispatch(hl.dsp.group.move_window({ direction = dir }))
					if result.ok then
						try_merge(list, idx + 1, retry_list, on_pass_done)
					else
						try_dir()
					end
				end
				try_dir()
			end, FOCUS_SETTLE)
		end

		local function run_pass(list)
			if #list == 0 then
				return
			end
			try_merge(list, 1, {}, function(retry_list)
				if #retry_list > 0 and #retry_list < #list then
					run_pass(retry_list)
				end
			end)
		end

		local remaining = {}
		for i = 2, #addrs do
			table.insert(remaining, addrs[i])
		end
		run_pass(remaining)
	end, FOCUS_SETTLE)
end

-- Toggle between dwindle and the centred-master layout configured below.
-- Switching in promotes the focused window to master, so it lands in the
-- middle half of the monitor with the rest stacked either side.
local function toggle_center_master()
	if hl.get_config("general.layout") == "master" then
		hl.config({ general = { layout = "dwindle" } })
		return
	end

	hl.config({ general = { layout = "master" } })
	-- The layout swap lands a tick later, so the master layoutmsg has to wait
	-- for it; dispatching straight away still reaches the dwindle layout,
	-- which rejects it.
	hl.timer(function()
		hl.dispatch(hl.dsp.layout("swapwithmaster master"))
	end, FOCUS_SETTLE)
end

-- Scratch call note: show/hide it if its window exists, otherwise open one. The script
-- reattaches to the `scratchnote` tmux session if the window was closed by accident.
local function toggle_scratchnote()
	if #hl.get_windows({ class = "scratchnote" }) > 0 then
		hl.dispatch(hl.dsp.workspace.toggle_special("scratch"))
	else
		hl.dispatch(
			hl.dsp.exec_cmd("kitty --class scratchnote -e ~/.local/bin/uv run --script ~/.local/bin/custom/scratchnote.py")
		)
	end
end

-- Call windows (a Meet tab dragged out into its own Chrome window, a popped-out Slack
-- huddle) share special:scratch with the note, so SUPER+N shows the note over the call.
-- Windows are only moved onto scratch when they open, never on later title changes, so
-- the main Chrome/Slack window isn't moved just because a Meet tab or huddle has focus.
-- Title changes can only move a window off scratch (see evict_from_scratch).
-- SUPER+CTRL+N sends the focused window there by hand, for a call the check missed, and
-- brings it back again.
local CALL_RECHECK = { timeout = 1500, type = "oneshot" }
-- Addresses of windows sent to scratch by hand; they stay whatever their title.
local pinned_to_scratch = {}

local function is_call_window(win)
	local title = win.title or ""
	if win.class == "google-chrome" then
		return title:find("^Meet %- ") ~= nil or title:find("^Meet – ") ~= nil
	end
	if win.class == "slack" then
		-- A huddle pop-out is titled like any channel ("Libby - Ember - Slack"). Once a
		-- second Slack window is open, Slack marks the main one "... - Slack [Main]", so
		-- every other Slack window is a call.
		return #hl.get_windows({ class = "slack" }) > 1
			and title:find(" %- Slack$") ~= nil
			and title:find("[Main]", 1, true) == nil
	end
	return false
end

-- Float the call left of the note (which sits at 35–65% across), so neither covers the other.
local function send_to_scratch(win)
	local target = "address:" .. win.address
	hl.dispatch(hl.dsp.window.move({ workspace = "special:scratch", follow = false, window = target }))
	if not win.floating then
		hl.dispatch(hl.dsp.window.float({ window = target })) -- toggles, hence the check
	end
	local mon = win.monitor
	if mon then
		hl.dispatch(hl.dsp.window.resize({ x = mon.width * 0.33, y = mon.height * 0.6, window = target }))
		hl.dispatch(hl.dsp.window.move({ x = mon.x + mon.width * 0.01, y = mon.y + mon.height * 0.04, window = target }))
		-- Bring the layer up with the call focused (toggling while it's showing would hide it).
		local shown = mon.active_special_workspace
		if not (shown and shown.name == "special:scratch") then
			hl.dispatch(hl.dsp.workspace.toggle_special("scratch"))
		end
	end
	hl.dispatch(hl.dsp.focus({ window = target }))
end

-- Hyprland opens new windows on the special workspace whenever it's showing, so with the
-- note up every app launched would join it. Send them to the regular workspace behind
-- instead, keeping the note floating on top (clicks reach them via special_fallthrough).
local function keep_off_scratch(win)
	local regular = win.monitor and win.monitor.active_workspace
	if not regular then
		return
	end
	local target = "address:" .. win.address
	hl.dispatch(hl.dsp.window.move({ workspace = regular.id, follow = false, window = target }))
	hl.dispatch(hl.dsp.focus({ window = target }))
end

hl.on("window.open", function(win)
	if win.class == "scratchnote" then
		return
	end
	local on_scratch = win.workspace and win.workspace.name == "special:scratch"
	if is_call_window(win) then
		-- Even if it opened straight onto the showing layer, it still needs floating/placing.
		send_to_scratch(win)
		return
	end
	if on_scratch then
		keep_off_scratch(win)
	end
	-- Chrome and Slack can map a window before giving it its real title.
	if win.class == "google-chrome" or win.class == "slack" then
		local address = win.address
		hl.timer(function()
			local later = hl.get_window("address:" .. address)
			if later and later.workspace and later.workspace.name ~= "special:scratch" and is_call_window(later) then
				send_to_scratch(later)
			end
		end, CALL_RECHECK)
	end
end)

-- Move a window off special:scratch to the regular workspace behind it.
local function return_from_scratch(win)
	local regular = win.monitor and win.monitor.active_workspace
	if not regular then
		return
	end
	pinned_to_scratch[win.address] = nil
	local target = "address:" .. win.address
	hl.dispatch(hl.dsp.window.move({ workspace = regular.id, follow = false, window = target }))
	-- send_to_scratch floated the Meet window; Slack huddles float by themselves.
	if win.class == "google-chrome" and win.floating then
		hl.dispatch(hl.dsp.window.float({ window = target })) -- toggles, hence the check
	end
end

-- Only the note and call windows belong on special:scratch. Anything else that ends up
-- there goes back to the regular workspace behind it: a call window whose call has ended
-- (the Meet window reused for Gmail), or a window Hyprland drops onto the showing layer.
local function evict_from_scratch(address)
	local win = hl.get_window("address:" .. address)
	if not (win and win.workspace and win.workspace.name == "special:scratch") then
		pinned_to_scratch[address] = nil -- moved off scratch, so treated like any other window again
		return
	end
	if pinned_to_scratch[address] or win.class == "scratchnote" or is_call_window(win) then
		return
	end
	return_from_scratch(win)
end

-- Rechecked after a pause so a brief title change mid-call doesn't eject the call.
local CALL_ENDED_GRACE = { timeout = 3000, type = "oneshot" }
-- Let the move land before reading where the window is.
local MOVE_SETTLE = { timeout = 100, type = "oneshot" }

hl.on("window.title", function(win)
	if not (win and win.workspace and win.workspace.name == "special:scratch") then
		return
	end
	if win.class == "scratchnote" or is_call_window(win) then
		return
	end
	local address = win.address
	hl.timer(function()
		evict_from_scratch(address)
	end, CALL_ENDED_GRACE)
end)

hl.on("window.move_to_workspace", function(win)
	if not (win and win.address) then
		return
	end
	local address = win.address
	hl.timer(function()
		evict_from_scratch(address)
	end, MOVE_SETTLE)
end)

hl.on("window.close", function(win)
	if win and win.address then
		pinned_to_scratch[win.address] = nil
	end
end)

-- Send the focused window to special:scratch, or bring it back if it's already there.
local function toggle_window_on_scratch()
	local win = hl.get_active_window()
	if not win or win.class == "scratchnote" then
		return
	end
	if win.workspace and win.workspace.name == "special:scratch" then
		return_from_scratch(win)
	else
		pinned_to_scratch[win.address] = true
		send_to_scratch(win)
	end
end

hl.bind(mainMod .. " + A", toggle_center_master)
hl.bind(mainMod .. " + N", toggle_scratchnote)
-- Show/hide the note + call layer without starting a new note.
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.workspace.toggle_special("scratch"))
hl.bind(mainMod .. " + CTRL + N", toggle_window_on_scratch)
hl.bind(mainMod .. " + M", toggle_group_workspace)
hl.bind(mainMod .. " + CTRL + R", hl.dsp.exec_cmd("hyprctl reload"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("~/.local/bin/custom/cliphist.sh"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd("~/.config/waybar/launch.sh"))
hl.bind(mainMod .. " + CTRL + B", hl.dsp.exec_cmd("~/.config/waybar/toggle.sh"))
hl.bind(
	mainMod .. " + CTRL + W",
	hl.dsp.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/wallpaper.py local")
)
hl.bind(
	mainMod .. " + SHIFT + W",
	hl.dsp.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/wallpaper.py select")
)
hl.bind(
	mainMod .. " + CTRL + T",
	hl.dsp.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/waybar_theme.py")
)
hl.bind(
	mainMod .. " + I",
	hl.dsp.exec_cmd(
		'pkill hypridle && notify-send -a "System" -i "caffeine-on" "Caffeine Mode" "Hypridle paused. System will stay awake." || (hypridle & notify-send -a "System" -i "caffeine-off" "Normal Mode" "Hypridle started. Idle timers enabled.")'
	)
)

hl.bind(mainMod .. " + 1", hl.dsp.focus({ workspace = 1 }))
hl.bind(mainMod .. " + 2", hl.dsp.focus({ workspace = 2 }))
hl.bind(mainMod .. " + 3", hl.dsp.focus({ workspace = 3 }))
hl.bind(mainMod .. " + 4", hl.dsp.focus({ workspace = 4 }))
hl.bind(mainMod .. " + 5", hl.dsp.focus({ workspace = 5 }))
hl.bind(mainMod .. " + 6", hl.dsp.focus({ workspace = 6 }))
hl.bind(mainMod .. " + 7", hl.dsp.focus({ workspace = 7 }))
hl.bind(mainMod .. " + 8", hl.dsp.focus({ workspace = 8 }))
hl.bind(mainMod .. " + 9", hl.dsp.focus({ workspace = 9 }))
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = 10 }))

hl.bind(mainMod .. " + SHIFT + 1", hl.dsp.window.move({ workspace = 1 }))
hl.bind(mainMod .. " + SHIFT + 2", hl.dsp.window.move({ workspace = 2 }))
hl.bind(mainMod .. " + SHIFT + 3", hl.dsp.window.move({ workspace = 3 }))
hl.bind(mainMod .. " + SHIFT + 4", hl.dsp.window.move({ workspace = 4 }))
hl.bind(mainMod .. " + SHIFT + 5", hl.dsp.window.move({ workspace = 5 }))
hl.bind(mainMod .. " + SHIFT + 6", hl.dsp.window.move({ workspace = 6 }))
hl.bind(mainMod .. " + SHIFT + 7", hl.dsp.window.move({ workspace = 7 }))
hl.bind(mainMod .. " + SHIFT + 8", hl.dsp.window.move({ workspace = 8 }))
hl.bind(mainMod .. " + SHIFT + 9", hl.dsp.window.move({ workspace = 9 }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = 10 }))

hl.bind(mainMod .. " + CTRL + Tab", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(mainMod .. " + CTRL + SHIFT + Tab", hl.dsp.focus({ workspace = "m-1" }))

hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -q s +10%"))
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -q s 10%-"))
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ 0 && pactl set-sink-volume @DEFAULT_SINK@ +5%"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ 0 && pactl set-sink-volume @DEFAULT_SINK@ -5%"),
	{ locked = true, repeating = true }
)
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ toggle"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("~/.local/bin/custom/mic-lock.sh toggle"))

-- Dictation (hyprwhspr): hold SUPER+R or middle mouse to talk, SUPER+SHIFT+R to toggle,
-- SUPER+ALT+R to discard. Middle click only starts recording once held past 0.25s;
-- shorter clicks are replayed through ydotoold, whose virtual mouse is excluded here
-- so the replayed click reaches the app instead of re-triggering these binds.
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("~/.local/bin/custom/dictation.sh press"))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd("~/.local/bin/custom/dictation.sh release"), { release = true })
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("~/.local/bin/custom/dictation.sh toggle"))
hl.bind(mainMod .. " + ALT + R", hl.dsp.exec_cmd("~/.local/bin/custom/dictation.sh cancel"))
local not_ydotool = { inclusive = false, list = { "ydotoold-virtual-device", "ydotoold-virtual-device-1" } }
hl.bind("mouse:274", hl.dsp.exec_cmd("~/.local/bin/custom/dictation.sh press 0.25"), { device = not_ydotool })
hl.bind(
	"mouse:274",
	hl.dsp.exec_cmd("~/.local/bin/custom/dictation.sh release click"),
	{ release = true, device = not_ydotool }
)
-- Trackpad-only: a swipe can't be held, so down toggles and up discards.
hl.gesture({
	fingers = 3,
	direction = "down",
	action = function()
		hl.dispatch(hl.dsp.exec_cmd("~/.local/bin/custom/dictation.sh toggle"))
	end,
})
hl.gesture({
	fingers = 3,
	direction = "up",
	action = function()
		hl.dispatch(hl.dsp.exec_cmd("~/.local/bin/custom/dictation.sh cancel"))
	end,
})
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"))
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"))

hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag())
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize())
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

hl.layer_rule({
	match = { namespace = "selection" },
	blur = false,
})

hl.layer_rule({
	match = { namespace = "slurp" },
	blur = false,
})

hl.window_rule({
	match = {
		class = "(dotfiles-floating)",
	},
	float = true,
	size = "1000 700",
	center = true,
})

hl.config({
	input = {
		kb_layout = "gb",
		numlock_by_default = true,
		follow_mouse = 1,
		mouse_refocus = false,
		-- Clicks reach the normal workspace behind a special workspace of only floating
		-- windows, e.g. the scratch call note (SUPER+N).
		special_fallthrough = true,
		sensitivity = 0,
		touchpad = {
			natural_scroll = true,
			scroll_factor = 1.0,
		},
	},
	-- -----------------------------------------------------
	-- General
	-- -----------------------------------------------------
	general = {
		gaps_in = 10,
		gaps_out = 14,
		border_size = 3,
		col = {
			active_border = color11,
			inactive_border = color8,
		},
		layout = "dwindle",
		resize_on_border = true,
	},
	-- -----------------------------------------------------
	-- Decoration
	-- -----------------------------------------------------
	decoration = {
		rounding = 10,
		active_opacity = 1.0,
		inactive_opacity = 0.9,
		fullscreen_opacity = 1.0,
		-- blur {
		--     enabled = true
		--     size = 6
		--     passes = 2
		--     new_optimizations = on
		--     ignore_opacity = true
		--     xray = true
		-- }
		shadow = {
			enabled = true,
			range = 30,
			render_power = 3,
			color = 0x66000000,
		},
	},
	-- -----------------------------------------------------
	-- Animations
	-- -----------------------------------------------------
	animations = {
		enabled = true,
	},
	-- -----------------------------------------------------
	-- Layouts
	-- -----------------------------------------------------
	dwindle = {
		preserve_split = true,
	},
	-- Centred-master layout, toggled on demand by SUPER+A (see keybindings).
	-- The focused window takes the middle 60% of the screen, the rest stack
	-- in columns either side of it.
	master = {
		orientation = "center",
		mfact = 0.6,
		-- Centre the master at every slave count, including none. Anything
		-- higher makes Hyprland fall back to center_master_fallback (left)
		-- below the threshold.
		slave_count_for_center_master = 0,
		-- Hold the centred position with no slaves at all, instead of letting a
		-- lone window stretch across the whole monitor.
		always_keep_position = true,
	},
	misc = {
		disable_hyprland_logo = true,
		disable_splash_rendering = true,
		initial_workspace_tracking = 1,
		-- Let a fresh lock client take over a dead session lock. Without this,
		-- a hyprlock crash on resume strands the session: the compositor keeps
		-- the lock, no new hyprlock can attach, and the only way back in is
		-- hl.clear_crashed_lockscreen() from another TTY.
		allow_session_lock_restore = true,
	},
	render = {
		-- Don't flip the monitor into HDR when a fullscreen window (e.g. Chrome)
		-- advertises HDR content. The switch needs a full modeset on amdgpu, which
		-- blanks the screen for a couple of seconds entering and leaving fullscreen.
		cm_auto_hdr = 0,
	},
	binds = {
		workspace_back_and_forth = false,
		allow_workspace_cycles = true,
	},
	-- -----------------------------------------------------
	-- Window Rules
	-- -----------------------------------------------------
	-- Zoom: Disable animations, shadows and floating for toolbars
	-- -----------------------------------------------------
	-- Keybindings
	-- -----------------------------------------------------
	-- Core Applications
	-- Window Management
	-- Vim Motions (Focus)
	-- Resizing
	-- Custom Script Bindings (from dotfiles/scripts)
	-- Actions from ML4W
	-- Workspaces
	-- Next/Previous Workspace
	-- Fn keys
	-- Mouse Bindings
	-- Layer Rules
	-- General floating
})

-- -----------------------------------------------------
-- Docked / undocked monitor handling
-- -----------------------------------------------------
local function monitor_name(mon)
	if type(mon) == "string" then
		return mon
	end
	return mon.name
end

local function apply_docked(name)
	hl.monitor({ output = name, mode = "preferred", position = "0x0", scale = "1" })
	hl.monitor({ output = "eDP-1", disabled = true })
end

local function apply_undocked()
	hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = "1", disabled = false })
end

-- Hyprland substitutes a headless "FALLBACK" output whenever no real monitor
-- is left, and it fires monitor.added/removed just like a physical one. Taking
-- it for an external dock is what used to kill the laptop screen on unplug:
-- monitor.removed(DP-2) enabled eDP-1, then monitor.added(FALLBACK) docked to
-- the phantom and disabled it again.
local function is_external(name)
	return name ~= nil and name ~= "eDP-1" and name ~= "FALLBACK"
end

local function find_external_monitor()
	for _, mon in ipairs(hl.get_monitors()) do
		local name = monitor_name(mon)
		if is_external(name) then
			return name
		end
	end
	return nil
end

local function check_dock_state()
	local external = find_external_monitor()
	if external then
		apply_docked(external)
	else
		apply_undocked()
	end
end

check_dock_state()

-- Both events re-derive the state rather than assuming it: hl.get_monitors()
-- has already dropped a monitor by the time monitor.removed fires (verified),
-- so the list is authoritative in both directions. This also means unplugging
-- one of two externals re-docks to the other instead of falling back to the
-- laptop panel, which the previous unconditional apply_undocked() got wrong.
hl.on("monitor.added", function(mon)
	if is_external(monitor_name(mon)) then
		check_dock_state()
	end
end)

hl.on("monitor.removed", function(mon)
	if is_external(monitor_name(mon)) then
		check_dock_state()
	end
end)

hl.on("hyprland.start", function()
	-- hyprwhspr is started here rather than enabled: without uwsm, graphical-session.target never activates
	hl.exec_cmd(
		"dbus-update-activation-environment --systemd WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE XDG_CURRENT_DESKTOP=hyprland XCURSOR_THEME XCURSOR_SIZE && systemctl --user start hyprwhspr"
	)
	hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Amber'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size 36")
	hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
	hl.exec_cmd("swaync")
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("wl-paste --watch cliphist store")
	hl.exec_cmd("~/.config/waybar/launch.sh")
	hl.exec_cmd("~/.local/bin/uv run --script ~/.local/bin/custom/rofi/wallpaper.py fetch")
	hl.exec_cmd("hyprctl setcursor Bibata-Modern-Amber 36")
	hl.exec_cmd(
		"~/.local/bin/uv run --script ~/.local/bin/custom/rofi/specific_code_project.py ~/code/ember-data-processing",
		{ workspace = "1 silent" }
	)
	hl.exec_cmd("google-chrome-stable", { workspace = "2 silent" })
	hl.exec_cmd("gtk-launch slack", { workspace = "3 silent" })
	hl.exec_cmd("gtk-launch com.github.th-ch.youtube-music", { workspace = "7 silent" })
	hl.exec_cmd("zen-browser", { workspace = "9 silent" })

	-- hyprland.start fires before aquamarine finishes enumerating monitors
	-- that were already connected at boot, so checking synchronously here
	-- would only ever see eDP-1. Defer briefly so already-connected external
	-- monitors are visible in hl.get_monitors() by the time we check.
	hl.timer(check_dock_state, { timeout = 1000, type = "oneshot" })
end)
