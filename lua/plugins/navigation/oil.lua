-- Edit directories like normal Neovim buffers (`-`); complements `<leader>-` (yazi.nvim).
return {
  'stevearc/oil.nvim',
  lazy = false, -- handles `nvim <dir>` cleanly without netrw
  keys = {
    { '-', '<cmd>Oil<cr>', desc = 'Open parent directory (Oil)' },
  },
  opts = {
    default_file_explorer = true,
    delete_to_trash = true,
    skip_confirm_for_simple_edits = true,
    view_options = {
      show_hidden = true,
    },
    keymaps = {
      ['<C-h>'] = false, -- keep tmux/window navigation
      ['<C-l>'] = false,
      ['<C-r>'] = 'actions.refresh',
    },
  },
}
