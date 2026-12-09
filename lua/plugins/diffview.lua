return {
  'dlyongemallo/diffview-plus.nvim',
  version = '*',
  cmd = { 'DiffviewOpen', 'DiffviewFileHistory' },
  keys = {
    { '<leader>gd', '<cmd>DiffviewOpen<cr>', desc = 'Git diff view' },
    { '<leader>gh', '<cmd>DiffviewFileHistory %<cr>', desc = 'File git history' },
  },
  opts = {},
}
