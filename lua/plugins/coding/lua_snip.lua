return {
  'L3MON4D3/LuaSnip',
  event = 'InsertEnter',
  version = 'v2.*',
  build = 'make install_jsregexp',
  config = function()
    local ls = require 'luasnip'

    ls.config.set_config {
      enable_autosnippets = true,
      store_selection_keys = '<Tab>',
    }

    ls.filetype_extend('plaintex', { 'tex' })
    ls.filetype_extend('latex', { 'tex' })

    vim.keymap.set('i', '<Tab>', function()
      return ls.expand_or_jumpable() and '<Plug>luasnip-expand-or-jump' or '<Tab>'
    end, { expr = true, silent = true, desc = 'LuaSnip expand or jump' })
    vim.keymap.set('s', '<Tab>', function()
      return ls.jumpable(1) and '<Plug>luasnip-jump-next' or '<Tab>'
    end, { expr = true, silent = true, desc = 'LuaSnip jump next' })
    vim.keymap.set({ 'i', 's' }, '<S-Tab>', function()
      return ls.jumpable(-1) and '<Plug>luasnip-jump-prev' or '<S-Tab>'
    end, { expr = true, silent = true, desc = 'LuaSnip jump prev' })
    vim.keymap.set({ 'i', 's' }, '<C-f>', function()
      return ls.choice_active() and '<Plug>luasnip-next-choice' or '<C-f>'
    end, { expr = true, silent = true, desc = 'LuaSnip next choice' })

    require('luasnip.loaders.from_lua').load {
      paths = vim.fs.joinpath(vim.fn.stdpath 'config', 'LuaSnip'),
    }
  end,
}
