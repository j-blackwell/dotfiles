local save_dir = vim.fn.expand("~/Pictures/codesnap")

-- Render the selection to a temp PNG and open it in swappy to annotate, copy
-- or save. swappy's config reads SWAPPY_SAVE_DIR for its save_dir.
local function snap_to_swappy()
	local ok, err = pcall(function()
		local config = require("codesnap.config").get_config()
		config.save_path = vim.fn.tempname() .. ".png"
		require("generator").save_snapshot(config)
		vim.fn.jobstart({ "swappy", "-f", config.save_path }, {
			detach = true,
			env = { SWAPPY_SAVE_DIR = save_dir },
		})
	end)
	if not ok then
		vim.notify(tostring(err), vim.log.levels.ERROR)
	end
end

return {
	"mistricky/codesnap.nvim",
	build = "make build_generator",
	cmd = "CodeSnapSwappy",
	keys = {
		{ "<leader>cs", ":CodeSnapSwappy<cr>", mode = "x", desc = "Open selected code snapshot in swappy" },
	},
	opts = {
		has_breadcrumbs = true,
		bg_color = "#535c68",
	},
	config = function(_, opts)
		require("codesnap").setup(opts)
		vim.api.nvim_create_user_command("CodeSnapSwappy", snap_to_swappy, { range = "%" })
	end,
}
