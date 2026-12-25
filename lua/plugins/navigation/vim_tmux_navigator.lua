return {
  'christoomey/vim-tmux-navigator',
  cmd = {
    'TmuxNavigateLeft',
    'TmuxNavigateDown',
    'TmuxNavigateUp',
    'TmuxNavigateRight',
    'TmuxNavigatePrevious',
    'TmuxNavigatorProcessList',
  },
  keys = {
    { '<c-h>', '<cmd>TmuxNavigateLeft<cr>', desc = 'Navigate left (tmux/win)' },
    { '<c-j>', '<cmd>TmuxNavigateDown<cr>', desc = 'Navigate down (tmux/win)' },
    { '<c-k>', '<cmd>TmuxNavigateUp<cr>', desc = 'Navigate up (tmux/win)' },
    { '<c-l>', '<cmd>TmuxNavigateRight<cr>', desc = 'Navigate right (tmux/win)' },
    { '<c-\\>', '<cmd>TmuxNavigatePrevious<cr>', desc = 'Navigate previous (tmux/win)' },
    -- Terminal mode: jump out of terminal without Esc first
    { '<c-h>', '<C-\\><C-n><cmd>TmuxNavigateLeft<cr>', mode = 't', desc = 'Navigate left (tmux/win)' },
    { '<c-j>', '<C-\\><C-n><cmd>TmuxNavigateDown<cr>', mode = 't', desc = 'Navigate down (tmux/win)' },
    { '<c-k>', '<C-\\><C-n><cmd>TmuxNavigateUp<cr>', mode = 't', desc = 'Navigate up (tmux/win)' },
    { '<c-l>', '<C-\\><C-n><cmd>TmuxNavigateRight<cr>', mode = 't', desc = 'Navigate right (tmux/win)' },
  },
}
