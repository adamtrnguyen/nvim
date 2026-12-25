return {
  'catppuccin/nvim',
  name = 'catppuccin',
  priority = 1000,
  config = function()
    require('catppuccin').setup {
      -- Avoid `auto_integrations = true`, which invokes `vim.pack.get` at boot (~4ms).
      auto_integrations = false,
      integrations = {
        blink_cmp = { enabled = true, style = 'bordered' },
        fidget = true,
        flash = true,
        gitsigns = true,
        grug_far = true,
        harpoon = true,
        lsp_trouble = true,
        mason = true,
        mini = { enabled = true, indentscope_color = 'overlay2' },
        snacks = true,
        treesitter_context = true,
        which_key = true,
      },
    }
    vim.cmd.colorscheme 'catppuccin-mocha'
  end,
}
