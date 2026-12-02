-- ============================================================================
-- Minimal Neovim — sensible defaults + 3 things:
--   1. find a file        (Space Space, or Cmd+P from the terminal, or Ctrl-p)
--   2. search all files   (Space /  — global "grep")
--   3. a file tree        (Space e  — toggle the sidebar)
--
-- This replaces LazyVim. The old config still lives in lua/ but is not loaded.
-- To go back to LazyVim: restore init.lua from git (it was just `require("config.lazy")`).
-- ============================================================================

-- Leader must be set before plugins load.
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- ---- sensible options ------------------------------------------------------
local opt = vim.opt
opt.number = true            -- line numbers
opt.mouse = "a"              -- mouse works everywhere
opt.clipboard = "unnamedplus"-- yank to the system clipboard
opt.ignorecase = true        -- case-insensitive search...
opt.smartcase = true         -- ...unless you type a capital
opt.termguicolors = true     -- true color
opt.signcolumn = "yes"
opt.expandtab = true         -- spaces, not tabs
opt.shiftwidth = 2
opt.tabstop = 2
opt.smartindent = true
opt.wrap = false
opt.scrolloff = 5
opt.splitright = true
opt.splitbelow = true
opt.undofile = true          -- persistent undo
opt.cursorline = true

-- ---- bootstrap lazy.nvim (plugin manager) ----------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({ "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git", "--branch=stable", lazypath })
end
vim.opt.rtp:prepend(lazypath)

-- ---- plugins (only what you asked for) -------------------------------------
require("lazy").setup({
  -- Dracula colorscheme (matches your terminal + tmux)
  { "Mofiqul/dracula.nvim", priority = 1000, lazy = false,
    config = function() vim.cmd.colorscheme("dracula") end },

  -- Fuzzy finder: powers both file search and global (live grep) search.
  -- Dirs to keep OUT of every search:
  { "ibhagwan/fzf-lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      winopts = { height = 0.85, width = 0.85, preview = { layout = "vertical" } },
      -- file search (Space Space)
      files = {
        rg_opts = [[--files --color=never -g "!.git" -g "!node_modules" -g "!.next" ]]
               .. [[-g "!dist" -g "!build" -g "!.turbo" -g "!coverage"]],
        fd_opts = [[--color=never --type f --exclude .git --exclude node_modules ]]
               .. [[--exclude .next --exclude dist --exclude build]],
      },
      -- global search (Space /)
      grep = {
        rg_opts = [[--column --line-number --no-heading --color=always --smart-case ]]
               .. [[-g "!.git" -g "!node_modules" -g "!.next" -g "!dist" -g "!build" ]]
               .. [[-g "!.turbo" -g "!coverage"]],
      },
    } },

  -- File tree sidebar (like VSCode's explorer)
  { "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      view = { width = 34 },
      renderer = { group_empty = true },
      hijack_directories = { enable = true, auto_open = true }, -- `nvim .` opens the tree
      filters = {
        git_ignored = true,          -- hide node_modules, dist, etc. (from .gitignore)
        dotfiles = true,             -- hide .git and other dot-folders (toggle with H)
        custom = { "^\\.git$", "node_modules" },
      },
    } },

  -- Start screen: Fuji + 静かな夜 (matches the wallpaper), shown on plain `nvim`
  { "goolord/alpha-nvim", event = "VimEnter",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
      local d = require("alpha.themes.dashboard")
      local sun = {
        "               ▄▄▄████▄▄▄               ",
        "            ▄██████████████▄            ",
        "          ▄██████████████████▄          ",
        "          ▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀          ",
        "           ▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀           ",
      }
      local fuji = {
        "              ▄▄▀▀▀▀▀▀▀▀▄▄              ",
        "           ▄▄▀  ▀▄▄▀▀▄▄▀  ▀▄▄           ",
        "        ▄▄▀                  ▀▄▄        ",
        "    ▄▄▀▀                        ▀▀▄▄    ",
        "▄▄▀▀                                ▀▀▄▄",
        "                                        ",
        "              静 か な 夜               ",
      }
      local header, hl = {}, {}
      for _, l in ipairs(sun) do table.insert(header, l); table.insert(hl, { { "AlphaSun", 0, -1 } }) end
      for i, l in ipairs(fuji) do
        table.insert(header, l)
        table.insert(hl, { { i == #fuji and "AlphaKanji" or "AlphaFuji", 0, -1 } })
      end
      d.section.header.val = header
      d.section.header.opts.hl = hl
      d.section.buttons.val = {
        d.button("f", "  Find file", "<cmd>FzfLua files<cr>"),
        d.button("r", "  Recent", "<cmd>FzfLua oldfiles<cr>"),
        d.button("g", "  Grep", "<cmd>FzfLua live_grep<cr>"),
        d.button("e", "  File tree", "<cmd>NvimTreeOpen<cr>"),
        d.button("c", "  Config", "<cmd>edit $MYVIMRC<cr>"),
        d.button("q", "  Quit", "<cmd>qa<cr>"),
      }
      for _, b in ipairs(d.section.buttons.val) do
        b.opts.hl, b.opts.hl_shortcut = "AlphaButton", "AlphaShortcut"
      end
      d.section.footer.val = "quiet night · dracula"
      d.section.footer.opts.hl = "AlphaFooter"
      local set = vim.api.nvim_set_hl
      set(0, "AlphaSun", { fg = "#ff79c6" })
      set(0, "AlphaFuji", { fg = "#bd93f9" })
      set(0, "AlphaKanji", { fg = "#f8f8f2", bold = true })
      set(0, "AlphaButton", { fg = "#f8f8f2" })
      set(0, "AlphaShortcut", { fg = "#ff79c6", bold = true })
      set(0, "AlphaFooter", { fg = "#6272a4", italic = true })
      require("alpha").setup(d.config)
    end },

  -- ---- VS Code-style extras ------------------------------------------------
  -- Tabs across the top (one per open file), with error counts from the LSP
  { "akinsho/bufferline.nvim", event = "VeryLazy",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = { options = {
      diagnostics = "nvim_lsp",
      always_show_bufferline = true,
      offsets = { { filetype = "NvimTree", text = "Explorer", text_align = "left", separator = true } },
    } } },

  -- Multiple cursors (⌘D adds the next match, ⌘⇧L all matches, Esc clears)
  { "jake-stewart/multicursor.nvim", branch = "1.0", event = "VeryLazy",
    config = function()
      local mc = require("multicursor-nvim")
      mc.setup()
      vim.keymap.set({ "n", "x" }, "<F37>", function() mc.matchAddCursor(1) end, { desc = "⌘D Add cursor at next match" })
      vim.keymap.set({ "n", "x" }, "<F43>", mc.matchAllAddCursors, { desc = "⌘⇧L Cursor on every match" })
      mc.addKeymapLayer(function(layerSet)
        layerSet("n", "<Esc>", function()
          if not mc.cursorsEnabled() then mc.enableCursors() else mc.clearCursors() end
        end)
      end)
    end },

  -- Code smarts: language servers (installed by Mason on first start)
  { "mason-org/mason.nvim", cmd = { "Mason", "MasonInstall", "MasonUpdate", "MasonUninstall", "MasonLog" },
    opts = { ui = { border = "rounded" } } },
  { "mason-org/mason-lspconfig.nvim", event = { "BufReadPre", "BufNewFile" },
    dependencies = { "mason-org/mason.nvim", "neovim/nvim-lspconfig", "saghen/blink.cmp" },
    opts = {
      -- TypeScript/JS, Python, Lua, JSON, HTML, CSS, Tailwind. Add more with :Mason
      ensure_installed = { "vtsls", "basedpyright", "lua_ls", "jsonls", "html", "cssls", "tailwindcss" },
      automatic_enable = true,
    },
    config = function(_, opts)
      vim.lsp.config("*", { capabilities = require("blink.cmp").get_lsp_capabilities() })
      vim.lsp.config("lua_ls", { settings = { Lua = { diagnostics = { globals = { "vim", "hs" } } } } })
      require("mason-lspconfig").setup(opts)
    end },

  -- Autocomplete popup (Tab or Enter accepts, like VS Code)
  { "saghen/blink.cmp", version = "1.*", event = "InsertEnter",
    opts = {
      keymap = { preset = "super-tab", ["<CR>"] = { "accept", "fallback" } },
      completion = { documentation = { auto_show = true, auto_show_delay_ms = 300 } },
      signature = { enabled = true },
    } },

  -- Proper syntax colours; a language's parser installs the first time you open one
  { "nvim-treesitter/nvim-treesitter", branch = "main", lazy = false, build = ":TSUpdate",
    config = function()
      local ts = require("nvim-treesitter")
      ts.install({ "typescript", "tsx", "javascript", "python", "lua", "json", "html", "css",
                   "bash", "markdown", "markdown_inline", "yaml", "toml", "gdscript" })
      vim.api.nvim_create_autocmd("FileType", {
        callback = function(ev)
          local lang = vim.treesitter.language.get_lang(ev.match)
          if not lang then return end
          if not pcall(vim.treesitter.start, ev.buf, lang)
             and vim.tbl_contains(ts.get_available(), lang) then
            ts.install(lang)   -- in the background; colours appear next time the file opens
          end
        end,
      })
    end },
}, {
  ui = { border = "rounded" },
  change_detection = { notify = false },
})

-- ---- keymaps ---------------------------------------------------------------
local map = vim.keymap.set

-- 1. FIND A FILE  (Space Space / Ctrl-p / terminal Cmd+P)
map("n", "<leader><leader>", "<cmd>FzfLua files<cr>",       { desc = "Find file" })
map("n", "<C-p>",            "<cmd>FzfLua files<cr>",       { desc = "Find file" })

-- 2. GLOBAL SEARCH across the project  (Space / or Ctrl-f)
map("n", "<leader>/",        "<cmd>FzfLua live_grep<cr>",   { desc = "Search in all files" })
map("n", "<C-f>",            "<cmd>FzfLua live_grep<cr>",   { desc = "Search in all files" })

-- 3. FILE TREE  (Space e toggles the sidebar; Space o focuses it)
map("n", "<leader>e",        "<cmd>NvimTreeToggle<cr>",     { desc = "Toggle file tree" })
map("n", "<leader>o",        "<cmd>NvimTreeFocus<cr>",      { desc = "Focus file tree" })

-- handy extras
map("n", "<leader>b",        "<cmd>FzfLua buffers<cr>",     { desc = "Open buffers" })
map("n", "<leader>w",        "<cmd>write<cr>",              { desc = "Save file" })
map("n", "<leader>q",        "<cmd>quit<cr>",               { desc = "Close window" })
map("n", "<Esc>",            "<cmd>nohlsearch<cr>",         { desc = "Clear search highlight" })

-- ---- VS Code keys (⌘ shortcuts) -------------------------------------------
-- kitty can't hand ⌘ to a program inside tmux, so the route is:
--   kitty (⌘P) → sends Ctrl+F1 → tmux checks "is this pane nvim?" → nvim sees <F25>
-- (a plain shell pane gets the shell version instead; see ~/.tmux.conf "VS Code keys").
--   Ctrl+F1..F12  = <F25>..<F36>     Ctrl+Shift+F1..F8 = <F37>..<F44>
local function close_buffer()   -- ⌘W: close the tab, keep the window layout
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].modified then
    local choice = vim.fn.confirm("Save changes to " .. vim.fn.expand("%:t") .. "?", "&Save\n&Don't save\n&Cancel", 1)
    if choice == 1 then vim.cmd.write() elseif choice ~= 2 then return end
  end
  vim.cmd("bprevious")
  if vim.api.nvim_get_current_buf() == buf then vim.cmd("enew") end
  pcall(vim.api.nvim_buf_delete, buf, { force = true })
end

local function goto_line()      -- ⌘G
  vim.ui.input({ prompt = "Go to line: " }, function(n)
    if n and tonumber(n) then vim.api.nvim_win_set_cursor(0, { math.min(tonumber(n), vim.fn.line("$")), 0 }) end
  end)
end

local nvi, nv = { "n", "i", "x" }, { "n", "x" }
map(nvi, "<F25>", "<cmd>FzfLua files<cr>",                 { desc = "⌘P Quick open file" })
map(nvi, "<F26>", "<cmd>FzfLua commands<cr>",              { desc = "⌘⇧P Command palette" })
map(nvi, "<F27>", "<cmd>FzfLua live_grep<cr>",             { desc = "⌘⇧F Search in project" })
map(nvi, "<F28>", "<cmd>FzfLua blines<cr>",                { desc = "⌘F Find in file" })
map(nvi, "<F29>", "<cmd>NvimTreeToggle<cr>",               { desc = "⌘B Toggle explorer" })
map(nvi, "<F30>", "<cmd>NvimTreeFocus<cr>",                { desc = "⌘⇧E Focus explorer" })
map(nvi, "<F31>", "<cmd>write<cr>",                        { desc = "⌘S Save" })
map(nvi, "<F32>", close_buffer,                            { desc = "⌘W Close tab" })
map("n", "<F33>", "gcc", { remap = true,                     desc = "⌘/ Toggle comment" })
map("x", "<F33>", "gc",  { remap = true,                     desc = "⌘/ Toggle comment" })
map("i", "<F33>", "<C-o>gcc", { remap = true,                desc = "⌘/ Toggle comment" })
map("n", "<F34>", "u",                                     { desc = "⌘Z Undo" })
map("i", "<F34>", "<C-o>u",                                { desc = "⌘Z Undo" })
map("n", "<F35>", "<C-r>",                                 { desc = "⌘⇧Z Redo" })
map("i", "<F35>", "<C-o><C-r>",                            { desc = "⌘⇧Z Redo" })
map(nvi, "<F36>", "<Esc>ggVG",                             { desc = "⌘A Select all" })
map(nvi, "<F38>", "<cmd>BufferLineCyclePrev<cr>",          { desc = "⌘⇧[ Previous tab" })
map(nvi, "<F39>", "<cmd>BufferLineCycleNext<cr>",          { desc = "⌘⇧] Next tab" })
map(nvi, "<F40>", vim.lsp.buf.code_action,                 { desc = "⌘. Quick fix" })
map(nvi, "<F41>", "<cmd>FzfLua lsp_document_symbols<cr>",  { desc = "⌘⇧O Go to symbol" })
map(nvi, "<F42>", goto_line,                               { desc = "⌘G Go to line" })
map(nvi, "<F44>", "<cmd>FzfLua diagnostics_workspace<cr>", { desc = "⌘⇧M Problems" })
map(nv,  "<F12>", "<cmd>FzfLua lsp_definitions<cr>",       { desc = "F12 Go to definition" })
map(nv,  "<F24>", "<cmd>FzfLua lsp_references<cr>",        { desc = "⇧F12 Find references" })  -- Shift+F12 arrives as F24
map(nv,  "<F2>",  vim.lsp.buf.rename,                      { desc = "F2 Rename symbol" })
-- ⌘D / ⌘⇧L (multi-cursor) are set in the multicursor plugin above.

vim.diagnostic.config({
  virtual_text = { prefix = "●" }, underline = true, severity_sort = true,
  float = { border = "rounded" },
})

-- move between splits with Ctrl + h/j/k/l
map("n", "<C-h>", "<C-w>h"); map("n", "<C-j>", "<C-w>j")
map("n", "<C-k>", "<C-w>k"); map("n", "<C-l>", "<C-w>l")

-- ---- built-in cheat sheet  (Space ?  — like tmux's Ctrl-b ?) ---------------
local cheatsheet = {
  "  NEOVIM CHEAT SHEET                         press  q  to close",
  "  ============================================================",
  "  Leader key = Space",
  "",
  "  FIND / SEARCH",
  "    Space Space    find a file         (also Cmd+P or Ctrl-p)",
  "    Space /        search in all files (also Ctrl-f)",
  "    Space b        switch open buffers",
  "",
  "  FILE TREE (sidebar)",
  "    Space e        toggle the tree",
  "    Space o        jump into the tree",
  "    in tree: Enter/click open · a new · r rename · d delete",
  "",
  "  WINDOWS",
  "    Ctrl h/j/k/l   move between splits",
  "    Space w        save file      Space q   close window",
  "",
  "  VIM BASICS",
  "    i  insert mode         Esc  back to normal mode",
  "    :w save   :q quit   :wq save & quit",
  "    /text  search in file    n / N  next / previous match",
  "    u  undo    Ctrl-r  redo",
  "    dd delete line    yy copy line    p paste",
  "",
  "  VS CODE KEYS  (work inside tmux; in a shell pane they do the shell version)",
  "    ⌘P  open file      ⌘⇧P  commands      ⌘⇧F  search project",
  "    ⌘F  find in file   ⌘B   explorer      ⌘⇧E  focus explorer",
  "    ⌘S  save           ⌘W   close tab     ⌘⇧[ ⌘⇧]  prev / next tab",
  "    ⌘/  comment        ⌘Z / ⌘⇧Z  undo / redo         ⌘A  select all",
  "    ⌘D  next match (multi-cursor)  ⌘⇧L all matches   Esc clears",
  "    F12 definition     ⇧F12 references    F2  rename   ⌘.  quick fix",
  "    ⌘⇧O symbols        ⌘G   go to line    ⌘⇧M problems   K  hover docs",
  "",
  "  HELP",
  "    Space ?        show this cheat sheet",
}

local function show_cheatsheet()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, cheatsheet)
  vim.bo[buf].modifiable = false
  vim.bo[buf].buftype = "nofile"
  local width, height = 80, #cheatsheet
  vim.api.nvim_open_win(buf, true, {
    relative = "editor", width = width, height = height,
    row = math.floor((vim.o.lines - height) / 2 - 1),
    col = math.floor((vim.o.columns - width) / 2),
    style = "minimal", border = "rounded", title = " help ", title_pos = "center",
  })
  for _, k in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", k, "<cmd>close<cr>", { buffer = buf, nowait = true })
  end
end
map("n", "<leader>?", show_cheatsheet, { desc = "Cheat sheet" })
