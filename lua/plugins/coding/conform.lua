-- The repo's own ruff when its virtualenv pins one, otherwise Mason's: a different
-- ruff version can sort imports and format differently from the repo's gate.
local function repo_ruff(_, ctx)
  return require('repo_venv').find(ctx.dirname, 'ruff') or 'ruff'
end

return { -- Autoformat
  'stevearc/conform.nvim',
  event = { 'BufWritePre' },
  cmd = { 'ConformInfo' },
  keys = {
    {
      '<leader>f',
      function()
        require('conform').format { async = true, lsp_format = 'fallback' }
      end,
      mode = '',
      desc = '[F]ormat buffer',
    },
  },
  opts = {
    notify_on_error = false,
    format_on_save = function(bufnr)
      -- Skip format-on-save for C (manual <leader>f still uses clang-format)
      if vim.bo[bufnr].filetype == 'c' then
        return nil
      end
      return {
        timeout_ms = 500,
        lsp_format = 'fallback',
      }
    end,
    formatters_by_ft = {
      lua = { 'stylua' },
      cpp = { 'clang-format' },
      c = { 'clang-format' },
      python = { 'ruff_fix', 'ruff_organize_imports', 'ruff_format' },
    },
    formatters = {
      ruff_fix = { command = repo_ruff },
      ruff_organize_imports = { command = repo_ruff },
      ruff_format = { command = repo_ruff },
    },
  },
}
