local map = vim.keymap.set
vim.g.mapleader = " "

vim.opt.expandtab = true -- Indent with 2 spaces
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2
vim.opt.softtabstop = 2
vim.opt.scroll = 10 -- Ctrl+D / Ctrl+U jump 10 lines
vim.opt.undofile = true -- Persistent undo (stored in stdpath("state")/undo)
vim.opt.clipboard = "unnamedplus" -- System clipboard
vim.opt.number = true -- Absolute number on the current line, relative elsewhere
vim.opt.relativenumber = true
vim.opt.ignorecase = true -- Search ignores case unless it has a capital
vim.opt.smartcase = true

map("n", "?", vim.fn.maparg("<C-l>", "n"), { desc = "Clear search highlighting and extra cursors" })
map("n", "U", "<C-r>", { desc = "Redo" })
map("n", "c", "gcc", { remap = true, desc = "Toggle comment" }) -- Built-in since Neovim 0.10
map("x", "c", "gc", { remap = true, desc = "Toggle comment" })

if vim.g.vscode then return end

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none", "https://github.com/folke/lazy.nvim.git", lazypath })
end
vim.opt.rtp:prepend(lazypath)

vim.opt.signcolumn = "yes" -- Always there, so text doesn't jump when signs appear
vim.opt.updatetime = 300 -- Highlight the symbol under the cursor sooner
vim.opt.foldlevelstart = 99 -- Start with all folds open
vim.opt.foldmethod = "expr" -- za folds the method or block under the cursor
vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.opt.foldtext = "" -- Folded lines keep their colors
vim.opt.scrolloff = 5 -- Lines kept visible around the cursor
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.breakindent = true -- Wrapped lines keep their indent and break between words
vim.opt.linebreak = true
vim.opt.confirm = true -- :q asks to save instead of failing
vim.opt.cursorline = true
vim.opt.winborder = "rounded"
vim.opt.showmode = false -- The status line shows it
require("vim._core.ui2").enable() -- Messages without "Press ENTER" (experimental)
vim.opt.fillchars = { eob = " " } -- No ~ below the end of the file
vim.diagnostic.config({
  virtual_text = true, severity_sort = true,
  signs = { text = { "󰅚", "󰀦", "󰋽", "󰌶" } }, -- Error, warning, info, hint
})

-- Neovim's own keys except gd, repeated for readable names in the shortcut lists
for lhs, m in pairs({
  gd = { "definition", "Go to definition" }, grt = { "type_definition", "Go to type" },
  grn = { "rename", "Rename" }, gra = { "code_action", "Code actions: fixes, refactorings" },
}) do map("n", lhs, function() vim.lsp.buf[m[1]]() end, { desc = m[2] }) end
map("n", "<leader>o", function()
  vim.lsp.buf.code_action({ context = { only = { "source.organizeImports" }, diagnostics = {} }, apply = true })
end, { desc = "Organize imports" })
-- An .editorconfig with insert_final_newline=false means "don't add one"; Neovim would also strip existing ones
require("editorconfig").properties.insert_final_newline = function(buf, val) vim.bo[buf].fixendofline = val == "true" end
local on = vim.api.nvim_create_autocmd
on("FileType", { callback = function() pcall(vim.treesitter.start) end })
on({ "TextYankPost", "TextPutPost" }, { callback = function() vim.hl.hl_op() end }) -- Flash what was copied or pasted
on("BufReadPost", { callback = function(e) -- Reopen files where they were left
  if not e.file:find("%.git/") then pcall(vim.cmd, 'normal! g`"') end
end })
on("CursorHold", { callback = function() -- Highlight other uses of the symbol under the cursor
  if vim.lsp.get_clients({ bufnr = 0, method = "textDocument/documentHighlight" })[1] then vim.lsp.buf.document_highlight() end
end })
on("CursorMoved", { callback = function() vim.lsp.buf.clear_references() end })

for _, key in ipairs({ "h", "j", "k", "l" }) do map("n", "<C-" .. key .. ">", "<C-w>" .. key) end
map("n", "yp", function() vim.fn.setreg("+", vim.fn.expand("%:p")) end, { desc = "Copy the file's path" })
map("n", "yr", function() vim.fn.setreg("+", vim.fn.expand("%:.")) end, { desc = "Copy the file's relative path" })
map("n", "<leader>z", "<cmd>packadd nvim.undotree | Undotree<CR>", { desc = "Undo history" })
map("n", "<leader>l", function() -- In the repository of the current file, so also in a submodule
  local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
  vim.cmd("tabnew")
  local buf = vim.api.nvim_get_current_buf()
  vim.fn.jobstart("lazygit", { term = true, cwd = root, on_exit = function() vim.api.nvim_buf_delete(buf, { force = true }) end })
  vim.cmd("startinsert")
end, { desc = "Lazygit" })

-- `v` without a file reopens the ones that were open in this folder
local session = vim.fn.stdpath("state") .. "/sessions/" .. vim.fs.slug(vim.fn.getcwd()) .. ".vim"
local plain = vim.fn.argc() == 0
vim.opt.sessionoptions = { "buffers", "folds", "tabpages", "winsize" }
on("StdinReadPre", { callback = function() plain = false end }) -- A man page or another pipe
on("VimEnter", { nested = true, callback = function()
  if plain and vim.uv.fs_stat(session) then vim.cmd("silent! source " .. vim.fn.fnameescape(session)) end
end })
on("VimLeavePre", { callback = function()
  local files = vim.iter(vim.fn.getbufinfo({ buflisted = 1 })):any(function(b) return vim.uv.fs_stat(b.name) ~= nil end)
  if not plain or not files then return end
  pcall(vim.cmd, "NvimTreeClose")
  vim.fn.mkdir(vim.fs.dirname(session), "p")
  vim.cmd("mksession! " .. vim.fn.fnameescape(session))
end })

require("lazy").setup({
  {
    "folke/tokyonight.nvim", -- Same theme as in the Ghostty config
    priority = 1000,
    config = function() vim.cmd.colorscheme("tokyonight-night") end,
  },
  {
    "nvim-lualine/lualine.nvim",
    event = "VeryLazy",
    opts = {
      options = { globalstatus = true, section_separators = { left = "", right = "" }, component_separators = "" },
      sections = {
        lualine_c = { { "filetype", icon_only = true, padding = { left = 1 } }, { "filename", path = 1 } },
        lualine_x = { "lsp_status" },
      },
      extensions = { "nvim-tree", "lazy" },
    },
  },
  {
    "nvim-tree/nvim-web-devicons", -- File icons, plus our own for common folders
    lazy = true,
    config = function()
      local folders = {}
      for _, f in ipairs({
        { "󱧶", "#7aa2f7", "src main app" }, { "󰬷", "#f7768e", "java kotlin" },
        { "󰙨", "#9ece6a", "test tests __tests__ e2e" }, { "󱁿", "#e0af68", "config resources .config" },
        { "󱋣", "#7dcfff", "db database migration migrations" }, { "󰡰", "#bb9af7", "api web client gateway" },
        { "󰢬", "#ff9e64", "auth security" }, { "󰉓", "#2ac3de", "components ui pages features" },
        { "󱧺", "#9ece6a", "scripts bin playbooks cronjobs" }, { "󰉏", "#bb9af7", "public assets images" },
        { "󰲂", "#7dcfff", "docs" }, { "󰚩", "#ff9e64", ".agent .claude skills" },
        { "", "#c0caf5", ".github" }, { "", "#ff9e64", ".git" },
        { "", "#f7768e", "node_modules" }, { "󰛫", "#737aa2", "build dist out target .gradle" },
      }) do
        for name in f[3]:gmatch("%S+") do folders[name] = { icon = f[1], color = f[2], name = "Folder" .. name:gsub("%W", "") } end
      end
      require("nvim-web-devicons").setup({ strict = true, override_by_filename = folders })
    end,
  },
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      git = { enable = false },
      update_focused_file = { enable = true },
      diagnostics = { enable = true, show_on_dirs = true },
      view = { signcolumn = "auto", width = function() return vim.g.TREE_WIDTH or 28 end },
      renderer = {
        group_empty = true, -- com/example/app on one line
        root_folder_label = false,
        indent_width = 1,
        indent_markers = { enable = true },
        icons = {
          diagnostics_placement = "after",
          padding = { icon = "  " }, -- The font draws icons wider than one cell
          web_devicons = { folder = { enable = true } },
        },
      },
      on_attach = function(buf)
        require("nvim-tree.api").map.on_attach.default(buf)
        local function resize(key, desc, width)
          map("n", key, function() vim.api.nvim_win_set_width(0, width()) end, { buffer = buf, desc = desc })
        end
        resize("<", "Narrower", function() return math.max(vim.api.nvim_win_get_width(0) - 4, 12) end)
        resize(">", "Wider", function() return vim.api.nvim_win_get_width(0) + 4 end)
        resize("=", "Fit the longest name", function()
          return vim.iter(vim.api.nvim_buf_get_lines(buf, 0, -1, false)):map(vim.fn.strdisplaywidth):fold(12, math.max) + 1
        end)
      end,
    },
    init = function()
      -- Keep the tree's width, however it was changed; an upper-case global is also saved between sessions
      on("WinResized", { callback = function()
        for _, win in ipairs(vim.v.event.windows) do
          local width = vim.api.nvim_win_get_width(win)
          if vim.bo[vim.api.nvim_win_get_buf(win)].filetype == "NvimTree" and width < vim.o.columns * 0.7 then
            vim.g.TREE_WIDTH = width
          end
        end
      end })
    end,
    cmd = "NvimTreeOpen", -- For the `o` alias
    keys = { { "t", "<cmd>NvimTreeToggle<CR>", desc = "File tree" } },
  },
  {
    "ibhagwan/fzf-lua",
    event = "VeryLazy", -- Also shows the menus of vim.ui.select, such as code actions
    opts = {
      ui_select = {},
      keymap = { fzf = { ["ctrl-q"] = "select-all+accept" } }, -- All results to the quickfix list
      grep = { rg_opts = "--hidden --glob=!.git --column --line-number --no-heading --color=always --smart-case --max-columns=4096 -e" },
    },
    keys = {
      { "<leader><leader>", "<cmd>FzfLua global<CR>", desc = "Search everywhere" },
      { "<leader>,", "<cmd>FzfLua buffers<CR>", desc = "Open files" },
      { "<leader>f", "<cmd>FzfLua live_grep<CR>", desc = "Find in files" },
      { "<leader>f", "<cmd>FzfLua grep_visual<CR>", mode = "x", desc = "Find the selection in files" },
      { "<leader>g", "<cmd>FzfLua files<CR>", desc = "Find files" },
      { "<leader>s", "<cmd>FzfLua lsp_live_workspace_symbols<CR>", desc = "Find classes and methods" },
      { "<leader>e", "<cmd>FzfLua diagnostics_workspace<CR>", desc = "Errors and warnings" },
      { "<leader>.", "<cmd>FzfLua resume<CR>", desc = "Repeat the last search" },
      { "<leader>?", "<cmd>FzfLua keymaps<CR>", desc = "All shortcuts" },
      { "grr", "<cmd>FzfLua lsp_references<CR>", desc = "Find references" },
      { "gri", "<cmd>FzfLua lsp_implementations<CR>", desc = "Go to implementation" },
      { "gO", "<cmd>FzfLua lsp_document_symbols<CR>", desc = "File outline" },
    },
  },
  { "MagicDuck/grug-far.nvim", opts = {}, keys = { { "<leader>F", "<cmd>GrugFar<CR>", mode = { "n", "x" }, desc = "Replace in files" } } },
  {
    "folke/flash.nvim",
    event = "VeryLazy",
    opts = {},
    keys = {
      { "s", function() require("flash").jump() end, mode = { "n", "x", "o" }, desc = "Jump to visible text" },
      { "S", function() require("flash").treesitter() end, mode = { "n", "x", "o" }, desc = "Select a block of code" },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter", -- Installs parsers, highlighting itself is built in
    build = function()
      require("nvim-treesitter").install({
        "bash", "css", "dockerfile", "groovy", "html", "java", "javascript", "json", "properties", "python", "sql",
        "toml", "tsx", "typescript", "xml", "yaml", "zsh",
      }, { force = true }):wait(300000)
    end,
  },
  { "saghen/blink.cmp", version = "1.*", opts = { keymap = { preset = "enter" }, signature = { enabled = true } } },
  {
    "folke/which-key.nvim", -- Lists the shortcuts that can follow a pressed key
    event = "VeryLazy",
    opts = {
      icons = { mappings = false },
      spec = {
        { "<leader>c", group = "Calls" }, { "<leader>d", group = "Debug" }, { "<leader>r", group = "Run" },
        { "<leader>t", group = "Types" }, { "<leader>w", group = "Workspace" }, { "gr", group = "Code" },
      },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter-context", -- Keeps the class and method on top while scrolling
    event = "VeryLazy",
    config = function()
      require("treesitter-context").setup({ max_lines = 3, trim_scope = "inner", multiline_threshold = 1 })
      local decl = "(%s name: (_) @context.start body: (_) @context.end) @context\n" -- Without the annotations above
      vim.treesitter.query.set("java", "context", vim.iter({
        "class_declaration", "interface_declaration", "enum_declaration", "record_declaration", "method_declaration",
      }):map(function(node) return decl:format(node) end):join(""))
    end,
  },
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },
  { "windwp/nvim-ts-autotag", ft = { "html", "javascriptreact", "typescriptreact", "xml" }, opts = {} },
  { "folke/ts-comments.nvim", event = "VeryLazy", opts = {} }, -- The right comment style inside JSX
  {
    "lewis6991/gitsigns.nvim",
    event = "BufReadPre",
    opts = {},
    keys = {
      { "]h", "<cmd>Gitsigns nav_hunk next<CR>", desc = "Next Git change" },
      { "[h", "<cmd>Gitsigns nav_hunk prev<CR>", desc = "Previous Git change" },
      { "<leader>h", "<cmd>Gitsigns preview_hunk<CR>", desc = "Show Git change" },
      { "<leader>u", "<cmd>Gitsigns reset_hunk<CR>", desc = "Undo Git change" },
      { "<leader>a", "<cmd>Gitsigns blame<CR>", desc = "Annotate with Git blame" },
    },
  },
  {
    "stevearc/conform.nvim", -- The project's own Prettier where it has one, else the language server
    opts = {
      default_format_opts = { lsp_format = "fallback" },
      formatters_by_ft = vim.iter({
        "css", "html", "javascript", "javascriptreact", "json", "jsonc", "markdown", "typescript", "typescriptreact", "yaml",
      }):fold({}, function(t, ft) t[ft] = { "prettier" } return t end),
    },
    keys = { { "<leader>=", function() require("conform").format({ timeout_ms = 5000 }) end, mode = { "n", "x" }, desc = "Format" } },
  },
  {
    "neovim/nvim-lspconfig",
    config = function() vim.lsp.enable({ "bashls", "eslint", "jsonls", "ruff", "ts_ls", "ty", "yamlls" }) end,
  },
  { "mfussenegger/nvim-dap", lazy = true }, -- Runs and debugs Java
  {
    "JetBrains/intellij-lsp.nvim", -- Java and Kotlin; downloads its server on first start
    opts = { accept_eula = true, region = "europe", data_sharing = "none", signature_help = false, document_highlight = false },
    config = function(_, opts)
      -- A repository with submodules opens as one project: one server for all its Gradle builds, as in IDEA
      local client = require("intellij-lsp.client")
      local find_root, find_build_root, config, init_options =
        client.find_root, client.find_build_root, client.config, client.init_options
      local function builds(root)
        if not vim.uv.fs_stat(root .. "/.gitmodules") then return {} end
        return vim.tbl_map(vim.fs.dirname, vim.fn.globpath(root .. "," .. root .. "/*", "*/settings.gradle", false, true))
      end
      local function widen(dir)
        local root = dir and vim.fs.root(dir, ".gitmodules")
        return root and #builds(root) > 0 and root or dir
      end
      client.find_root = function(buf) return widen(find_root(buf)) end
      client.find_build_root = function(cwd) return widen(find_build_root(cwd)) or #builds(cwd) > 0 and cwd or nil end
      client.config = function(root, ...)
        local c = config(root, ...)
        local folders = vim.tbl_map(function(d) return { uri = vim.uri_from_fname(d), name = vim.fs.basename(d) } end, builds(root))
        if #folders > 0 then c.workspace_folders = folders end
        return c
      end
      client.init_options = function(root, cfg)
        local o = init_options(root, cfg)
        for _, d in ipairs(builds(root)) do o.buildTools[vim.uri_from_fname(d)] = "gradle" end
        return o
      end
      require("intellij-lsp").setup(opts)
    end,
  },
}, { lockfile = vim.fs.dirname(vim.fn.resolve(vim.fn.stdpath("config") .. "/init.lua")) .. "/lazy-lock.json" })
