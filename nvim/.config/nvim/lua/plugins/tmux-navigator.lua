-- Ctrl-h/j/k/l moves between nvim splits and tmux panes as if they were one grid.
-- Pairs with 'christoomey/vim-tmux-navigator' in ~/.tmux.conf.
return {
  "christoomey/vim-tmux-navigator",
  cmd = { "TmuxNavigateLeft", "TmuxNavigateDown", "TmuxNavigateUp", "TmuxNavigateRight", "TmuxNavigatePrevious" },
  keys = {
    { "<c-h>", "<cmd>TmuxNavigateLeft<cr>", desc = "Go to left split/pane" },
    { "<c-j>", "<cmd>TmuxNavigateDown<cr>", desc = "Go to lower split/pane" },
    { "<c-k>", "<cmd>TmuxNavigateUp<cr>", desc = "Go to upper split/pane" },
    { "<c-l>", "<cmd>TmuxNavigateRight<cr>", desc = "Go to right split/pane" },
  },
}
