require("custom.keymaps.git_checkout")
require("custom.keymaps.git_copy_url")
require("custom.keymaps.claude_reference")
require("custom.keymaps.python")
require("custom.keymaps.dagster")

local function map(mode, lhs, rhs, opts)
	vim.keymap.set(mode, lhs, rhs, opts or {})
end

return {
	map("n", "Q", "@qj", { desc = "Apply the 'q' macro and move to the next line" }),
	map("n", "J", "Vj", { desc = "Select next line in visual block mode" }),
	map("v", "J", "j", { desc = "Select next line in visual block mode" }),
	map(
		"n",
		"<Leader>bnp",
		":e ./playground/",
		{ desc = "Create a new buffer with a new file in the playground folder" }
	),
	map("n", "<Leader>d%", ":call delete(@%)<CR>:bp<bar>bd#<CR>", { desc = "[D]elete the file of the current buffer" }),
	map("n", "<Leader>bd", "<CMD>bd<CR>", { desc = "[B]uffer [d]elete" }),
	map("n", "<Leader>bD", "<CMD>bd!<CR>", { desc = "[B]uffer [D]elete (force)" }),
	map("n", "<Leader>ba", "<CMD>bufdo bwipeout<CR>", { desc = "[B]uffer delete [a]ll" }),
	map("n", "<Leader>bA", "<CMD>bufdo bwipeout!<CR>", { desc = "[B]uffer delete [A]ll (force)" }),
	map("n", "<Leader>cL", ":LspStop<CR>:LspStart<CR>", { desc = "Restart the [L]SP" }),
	map("n", "<Leader>ll", ":Lazy<CR>", { desc = "Load [L]azy" }),
	map("n", "<S-h>", "<CMD>bprev<CR>", { desc = "Switch to previous buffer" }),
	map("n", "<S-l>", "<CMD>bnext<CR>", { desc = "Switch to next buffer" }),
	map("v", "<Leader>d", "yP", { desc = "[d]uplicate selection" }),
	map("n", "vag", "ggVG", { desc = "Entire file" }),
	map("n", "<Leader>rr", "diwcf=return <Esc>", { desc = "Replace assignment with return" }),
	map("n", "<Leader>ra", "ciw=<Esc>i", { desc = "Replace return with assignment" }),
	map("n", "<Leader>rd", '^sd"f:r=', { desc = "Replace dictionary entry with assignment" }),
	map("i", "<C-u>", "", { desc = "Remove ctrl+u" }),
	map("n", "<Leader>gc", "<CMD>GitClipboardCheckout<CR>", { desc = "Checkout from clipboard" }),
	map("n", "<leader>gl", "<CMD>GithubLink<CR>", { desc = "Copy GitHub link to clipboard" }),
	map("n", "<leader>gl", "<CMD>GithubLink<CR>", { desc = "Copy GitHub link to clipboard" }),
	map("n", "<leader>cip", "<CMD>PythonImportPath<CR>", { desc = "Copy Python import path (with symbol)" }),
	map("n", "<leader>cim", "<CMD>PythonModulePath<CR>", { desc = "Copy Python module path" }),
	map("n", "<leader>cii", "<CMD>PythonImportStatement<CR>", { desc = "Copy Python import statement" }),
	map("n", "<leader>cis", "<CMD>PythonSlimeSendImportStatement<CR>", { desc = "Slime send python import statement" }),
	map("n", "<leader>cda", "<CMD>DagsterGoToAsset<CR>", { desc = "Go-to search of current asset" }),
	map("n", "<leader>cdp", "<CMD>DagsterGoToAssetProd<CR>", { desc = "Go-to search of current asset in PROD." }),
	map(
		"n",
		"<leader>cdt",
		"<CMD>DagsterSwitchTransformationAndAsset<CR>",
		{ desc = "Switch between Asset and Transformation" }
	),
	map("n", "<leader>cdm", "<CMD>DagsterMaterialise<CR>", { desc = "Materialise asset under cursor" }),
}
