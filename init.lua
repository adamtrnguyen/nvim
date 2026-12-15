vim.o.termguicolors = true

-- Prevent legacy regex highlighter from running alongside treesitter
vim.cmd 'syntax manual'
vim.o.synmaxcol = 500

-- Leader key (must happen before plugins are loaded)
vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

vim.g.have_nerd_font = true

-- Disable unused providers
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_node_provider = 0

-- [[ Options ]]
vim.o.number = true
vim.o.mouse = 'a'
vim.o.showmode = false

-- Clipboard (OSC 52 for remote SSH)
vim.schedule(function()
  vim.o.clipboard = 'unnamedplus'
end)
vim.g.clipboard = {
  name = 'OSC 52',
  copy = {
    ['+'] = require('vim.ui.clipboard.osc52').copy '+',
    ['*'] = require('vim.ui.clipboard.osc52').copy '*',
  },
  paste = {
    ['+'] = function()
      return { vim.fn.getreg('', 1, true), vim.fn.getregtype '' }
    end,
    ['*'] = function()
      return { vim.fn.getreg('', 1, true), vim.fn.getregtype '' }
    end,
  },
}

vim.o.breakindent = true
vim.o.undofile = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.signcolumn = 'yes'
vim.o.updatetime = 400
vim.o.timeoutlen = 300
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.list = true
vim.o.listchars = 'tab:» ,trail:·,nbsp:␣'
vim.o.inccommand = 'split'
vim.o.cursorline = true
vim.o.scrolloff = 10
vim.o.confirm = true

-- Inside tmux, synchronized output makes tmux repaint the whole pane on every scroll
-- step instead of using the scroll region (tmux/tmux#5617), so it is off there.
-- Outside tmux it stays on. Undo: delete this block, or `:set termsync` for one session.
if vim.env.TMUX then
  vim.o.termsync = false
end

-- 0.12 features
vim.o.pumborder = 'single' -- border on completion popup

-- 0.12 ui2: new cmdline/messages UI (no more "Press ENTER")
vim.api.nvim_create_autocmd('UIEnter', {
  once = true,
  callback = function()
    require('vim._core.ui2').enable {}
  end,
})

-- Auto-reload files changed outside of nvim (0.13+ uses native libuv fs watchers)
vim.o.autoread = true

-- [[ Keymaps ]]
vim.keymap.set('n', '<Esc>', '<cmd>nohlsearch<CR>')
vim.keymap.set('n', '<leader>q', vim.diagnostic.setloclist, { desc = 'Open diagnostic location list ([Q])' })
vim.keymap.set('t', '<Esc><Esc>', '<C-\\><C-n>', { desc = 'Exit terminal mode' })

-- Diagnostic navigation (vim.diagnostic.jump — replaces deprecated goto_next/goto_prev)
vim.keymap.set('n', ']e', function()
  vim.diagnostic.jump { count = 1, severity = vim.diagnostic.severity.ERROR }
end, { desc = 'Next [E]rror' })
vim.keymap.set('n', '[e', function()
  vim.diagnostic.jump { count = -1, severity = vim.diagnostic.severity.ERROR }
end, { desc = 'Prev [E]rror' })
vim.keymap.set('n', ']w', function()
  vim.diagnostic.jump { count = 1, severity = vim.diagnostic.severity.WARN }
end, { desc = 'Next [W]arning' })
vim.keymap.set('n', '[w', function()
  vim.diagnostic.jump { count = -1, severity = vim.diagnostic.severity.WARN }
end, { desc = 'Prev [W]arning' })

-- Built-in Undotree (Neovim 0.12+ optional package; loaded on first use)
vim.keymap.set('n', '<leader>u', function()
  if vim.fn.exists ':Undotree' == 0 then
    vim.cmd.packadd 'nvim.undotree'
  end
  vim.cmd.Undotree()
end, { desc = 'Toggle [U]ndotree' })

-- NOTE: <C-hjkl> window nav is handled by vim-tmux-navigator plugin

-- [[ Autocommands ]]
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking (copying) text',
  group = vim.api.nvim_create_augroup('highlight-yank', { clear = true }),
  callback = function()
    vim.hl.hl_op()
  end,
})

-- [[ Plugin manager ]]
local lazypath = vim.fn.stdpath 'data' .. '/lazy/lazy.nvim'
if not vim.uv.fs_stat(lazypath) then
  local out = vim.fn.system { 'git', 'clone', '--filter=blob:none', '--branch=stable', 'https://github.com/folke/lazy.nvim.git', lazypath }
  if vim.v.shell_error ~= 0 then
    error('Error cloning lazy.nvim:\n' .. out)
  end
end
vim.opt.rtp:prepend(lazypath)

require('lazy').setup({
  { import = 'plugins.navigation' },
  { import = 'plugins.coding' },
  { import = 'plugins.git' },
  { import = 'plugins.ai' },
  { import = 'plugins.ui' },
  { import = 'plugins.leetcode' },
  { import = 'plugins.research' },
}, {
  ui = { icons = {} },
})

-- vim: ts=2 sts=2 sw=2 et
