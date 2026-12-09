return {
  'folke/sidekick.nvim',
  opts = {
    nes = { enabled = false },
    copilot = { status = { enabled = false } },
    cli = {
      mux = {
        backend = 'tmux',
        enabled = true,
        create = 'split',
        split = {
          vertical = true,
          size = 0.4,
        },
      },
      tools = {
        agy = {
          cmd = { 'agy' },
          is_proc = '\\<agy\\>',
          resume = { '--resume' },
          continue = { '--continue' },
        },
      },
    },
  },
  keys = {
    {
      '<leader>ii',
      function()
        require('sidekick.cli').toggle()
      end,
      desc = 'Sidekick toggle CLI',
    },
    {
      '<leader>is',
      function()
        require('sidekick.cli').select({ filter = { installed = true } })
      end,
      desc = 'Sidekick select CLI (agy/claude/opencode)',
    },
    {
      '<leader>id',
      function()
        require('sidekick.cli').close()
      end,
      desc = 'Sidekick detach CLI session',
    },
    {
      '<leader>it',
      function()
        require('sidekick.cli').send({ msg = '{this}' })
      end,
      mode = { 'n', 'x' },
      desc = 'Send cursor/selection ({this})',
    },
    {
      '<leader>if',
      function()
        require('sidekick.cli').send({ msg = '{file}' })
      end,
      desc = 'Send current file ({file})',
    },
    {
      '<leader>iv',
      function()
        require('sidekick.cli').send({ msg = '{selection}' })
      end,
      mode = 'x',
      desc = 'Send visual selection ({selection})',
    },
    {
      '<leader>ip',
      function()
        require('sidekick.cli').prompt()
      end,
      mode = { 'n', 'x' },
      desc = 'Sidekick prompt picker',
    },
    {
      '<leader>ia',
      function()
        require('sidekick.cli').toggle({ name = 'agy', focus = true })
      end,
      desc = 'Toggle agy pane',
    },
    {
      '<leader>ic',
      function()
        require('sidekick.cli').toggle({ name = 'claude', focus = true })
      end,
      desc = 'Toggle claude pane',
    },
    {
      '<leader>io',
      function()
        require('sidekick.cli').toggle({ name = 'opencode', focus = true })
      end,
      desc = 'Toggle opencode pane',
    },
  },
}
