local map = vim.keymap.set

vim.opt.expandtab = true -- Indent with 2 spaces
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.scroll = 10 -- Ctrl+D / Ctrl+U jump 10 lines
vim.opt.undofile = true -- Persistent undo (stored in stdpath("state")/undo)
vim.opt.clipboard = "unnamedplus" -- System clipboard
vim.opt.number = true -- Absolute number on the current line, relative elsewhere
vim.opt.relativenumber = true

map("n", "?", "<cmd>nohlsearch<CR>") -- Clear search highlighting
map("n", "U", "<C-r>") -- Redo
map("n", "c", "gcc", { remap = true }) -- Toggle comment (built-in since Neovim 0.10)
map("x", "c", "gc", { remap = true })

if vim.g.vscode then return end

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = { git = { enable = false } },
    keys = { { "t", "<cmd>NvimTreeToggle<CR>" } },
  },
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    opts = { defaults = { file_ignore_patterns = { "node_modules/", "^%.git/" } } },
    keys = {
      { " f", "<cmd>Telescope live_grep<CR>" }, -- Find in files
      { " g", "<cmd>Telescope find_files<CR>" }, -- Find files
    },
  },
})
