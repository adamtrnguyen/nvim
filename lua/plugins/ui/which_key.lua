return { -- Useful plugin to show pending keybinds.
  'folke/which-key.nvim',
  event = 'VeryLazy',
  opts = {
    -- delay between pressing a key and opening which-key (milliseconds);
    -- independent of vim.o.timeoutlen.
    delay = 200,
    icons = {
      mappings = vim.g.have_nerd_font,
    },
    spec = {
      { '<leader>s', group = '[S]earch' },
      { '<leader>t', group = '[T]oggle' },
      { '<leader>c', group = '[C]laude Code' },
      { '<leader>i', group = 'A[I] (Sidekick)' },
      { '<leader>p', group = 'Competitive [P]rogramming' },
      { '<leader>r', group = '[R]un' },
      { '<leader>x', group = 'Diagnostics (Trouble)' },
      { '<leader>g', group = '[G]it' },
      { '<leader>l', group = '[L]azy' },
    },
  },
}
