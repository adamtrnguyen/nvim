-- Script runner using snacks.nvim terminal (stays inside neovim, toggleable)
local RUNNER_OPTS = { win = { position = 'bottom', height = 0.3 } }

return {
  'folke/snacks.nvim',
  optional = true,
  keys = {
    {
      '<leader>rr',
      function()
        local file = vim.fn.expand '%:p'
        if file == '' then
          vim.notify('No file to run', vim.log.levels.WARN)
          return
        end
        Snacks.terminal.toggle('uv run python ' .. vim.fn.shellescape(file), RUNNER_OPTS)
      end,
      desc = '[R]un file with uv',
    },
    {
      '<leader>rc',
      function()
        local file = vim.fn.expand '%:p'
        vim.ui.input({ prompt = 'uv run: ', default = 'python ' .. vim.fn.shellescape(file) }, function(cmd)
          if cmd then
            Snacks.terminal('uv run ' .. cmd, RUNNER_OPTS)
          end
        end)
      end,
      desc = '[R]un [c]ustom uv command',
    },
    {
      '<leader>rt',
      function()
        Snacks.terminal(nil, RUNNER_OPTS)
      end,
      desc = '[R]un [t]erminal (toggle)',
    },
  },
}
