return {
  'kawre/leetcode.nvim',
  cmd = 'Leet',
  lazy = vim.fn.argv(0, -1) ~= 'leetcode.nvim',
  dependencies = {
    'nvim-lua/plenary.nvim',
    'MunifTanjim/nui.nvim',
    'folke/snacks.nvim',
  },
  opts = {
    lang = 'python3',
    cache = {
      update_interval = 60 * 60 * 24 * 7, -- weekly problem-list refresh
    },
    description = {
      position = 'left',
      width = '40%',
    },
    picker = { provider = 'snacks-picker' },
    plugins = {
      non_standalone = false,
    },
  },
}
