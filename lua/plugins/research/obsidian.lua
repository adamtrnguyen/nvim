-- lua/plugins/research/obsidian.lua
local vault = vim.fs.joinpath(vim.fn.expand '~', 'Library/CloudStorage/OneDrive-Personal/Obsidian Vault')

local function enable_markdown_conceal()
  vim.wo.conceallevel = 2
  vim.wo.concealcursor = 'nc'
end

local function toggle_markdown_conceal()
  if vim.wo.conceallevel == 0 then
    enable_markdown_conceal()
    vim.notify('Conceal enabled', vim.log.levels.INFO)
  else
    vim.wo.conceallevel = 0
    vim.notify('Conceal disabled', vim.log.levels.INFO)
  end
end

return {
  -- Migrated from epwalsh/obsidian.nvim 2026-09-13: community fork pushed to daily.
  'obsidian-nvim/obsidian.nvim',
  version = '3.*',
  ft = 'markdown',
  -- Not every machine has the vault. obsidian.nvim refuses to set up without
  -- a workspace ("At least one workspace is required!"), so where the folder
  -- is absent the plugin is not loaded. `cond`, not `enabled`: lazy.nvim keeps
  -- it installed.
  cond = function()
    return vim.uv.fs_stat(vault) ~= nil
  end,
  -- No dependencies: plenary is no longer needed, and completion is provided by
  -- the plugin's built-in obsidian-ls LSP server, which replaced the deprecated
  -- `completion.nvim_cmp` option.
  opts = {
    workspaces = {
      {
        name = 'notes',
        path = vault,
      },
    },
    ui = { enable = true },
  },
  config = function(_, opts)
    require('obsidian').setup(opts)

    -- Apply immediately for the first markdown buffer that triggered `ft = 'markdown'`.
    if vim.bo.filetype == 'markdown' then
      enable_markdown_conceal()
    end

    vim.api.nvim_create_autocmd('FileType', {
      group = vim.api.nvim_create_augroup('obsidian-markdown-conceal', { clear = true }),
      pattern = 'markdown',
      callback = enable_markdown_conceal,
    })

    -- Mapped under <leader>t ([T]oggle), not <leader>u, to avoid shadowing Undotree.
    vim.keymap.set('n', '<leader>tc', toggle_markdown_conceal, { desc = '[T]oggle Obsidian [C]onceal' })
  end,
}
