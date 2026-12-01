-- Copy an @path:line reference to the current line (or visual range) for pasting into Claude Code.
-- The path is relative to the file's git root, falling back to the working directory.

local function relative_path()
	local file = vim.fn.expand("%:p")
	local root = vim.fn.systemlist({ "git", "-C", vim.fn.fnamemodify(file, ":h"), "rev-parse", "--show-toplevel" })[1]
	if vim.v.shell_error == 0 and root and file:sub(1, #root + 1) == root .. "/" then
		return file:sub(#root + 2)
	end
	return vim.fn.fnamemodify(file, ":.")
end

-- Build the reference for the current line or visual range, and leave visual mode. Returns nil for an unnamed buffer.
local function build_reference()
	if vim.fn.expand("%") == "" then
		vim.notify("Buffer has no file", vim.log.levels.WARN)
		return nil
	end

	local first, last = vim.fn.line("v"), vim.fn.line(".")
	if first > last then
		first, last = last, first
	end
	local lines = first == last and tostring(first) or (first .. "-" .. last)

	local reference = "@" .. relative_path() .. ":" .. lines

	if vim.fn.mode():match("[vV\22]") then
		vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "n", false)
	end
	return reference
end

local function copy_reference()
	local reference = build_reference()
	if reference then
		vim.fn.setreg("+", reference)
		print("Copied: " .. reference)
	end
end

-- The id of the first window named "claude" in this nvim's tmux session.
local function claude_window()
	local session = vim.fn.systemlist({ "tmux", "display-message", "-p", "-t", vim.env.TMUX_PANE, "#{session_id}" })[1]
	if vim.v.shell_error ~= 0 then
		return nil
	end
	local windows = vim.fn.systemlist({ "tmux", "list-windows", "-t", session, "-F", "#{window_id} #{window_name}" })
	for _, line in ipairs(windows) do
		local id, name = line:match("^(%S+) (.*)$")
		if name == "claude" then
			return id
		end
	end
	return nil
end

-- Send the reference to the tmux "claude" window and switch to it, leaving the clipboard alone.
local function send_reference_to_claude()
	local reference = build_reference()
	if not reference then
		return
	end

	local window = vim.env.TMUX and claude_window()
	if not window then
		vim.fn.setreg("+", reference)
		print("Copied (no tmux window named claude): " .. reference)
		return
	end

	-- A bracketed paste stops Claude Code's @ autocomplete from swallowing the reference.
	vim.fn.system({ "tmux", "set-buffer", "-b", "claude_ref", "--", reference .. " " })
	vim.fn.system({ "tmux", "paste-buffer", "-p", "-d", "-b", "claude_ref", "-t", window })
	vim.fn.system({ "tmux", "select-window", "-t", window })
end

vim.keymap.set({ "n", "x" }, "<leader>ccy", copy_reference, { desc = "[C]laude: [y]ank reference (@path:line)" })
vim.keymap.set(
	{ "n", "x" },
	"<leader>ccs",
	send_reference_to_claude,
	{ desc = "[C]laude: [s]end reference to the tmux claude window" }
)

return {}
