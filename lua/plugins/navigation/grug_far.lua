-- Buffer-native multi-file search & replace (ripgrep + ast-grep).
local function resolve_ast_grep()
  local ok, repo_venv = pcall(require, 'repo_venv')
  if ok and type(repo_venv) == 'table' then
    local venv_bin = repo_venv.find(vim.fn.getcwd(), 'ast-grep')
    if venv_bin then
      return venv_bin
    end
  end
  return 'ast-grep'
end

return {
  'MagicDuck/grug-far.nvim',
  cmd = { 'GrugFar', 'GrugFarWithin' },
  keys = {
    {
      '<leader>sR',
      function()
        require('grug-far').open { transient = true }
      end,
      mode = { 'n', 'x' },
      desc = '[S]earch & [R]eplace (GrugFar)',
    },
    {
      '<leader>sA',
      function()
        require('grug-far').open {
          transient = true,
          engine = 'astgrep',
          engines = { astgrep = { path = resolve_ast_grep() } },
        }
      end,
      mode = { 'n', 'x' },
      desc = '[S]earch & Replace [A]ST (ast-grep)',
    },
  },
  opts = function()
    return {
      headerMaxWidth = 80,
      engines = {
        astgrep = {
          path = resolve_ast_grep(),
        },
      },
    }
  end,
}
