-- lua/plugins/research/vimtex.lua
return {
  'lervag/vimtex',
  lazy = false, -- must not lazy-load: inverse search needs :VimtexInverseSearch globally
  init = function()
    vim.g.vimtex_syntax_enabled = 1

    -- Viewer: Skim (forward + inverse search)
    -- Skim > Preferences > Sync:
    --   Command:   nvim     (or full path, e.g. /opt/homebrew/bin/nvim)
    --   Arguments: --headless -c "VimtexInverseSearch %line '%file'"
    vim.g.vimtex_view_method = 'skim'
    vim.g.vimtex_view_skim_sync = 1
    vim.g.vimtex_view_skim_activate = 1

    -- Compiler: latexmk (continuous). Real keys are `aux_dir`/`out_dir` (not `build_dir`).
    vim.g.vimtex_compiler_method = 'latexmk'
    vim.g.vimtex_compiler_latexmk = {
      aux_dir = 'build',
      out_dir = 'build',
      continuous = 1,
      callback = 1,
      options = {
        '-pdf',
        '-synctex=1',
        '-interaction=nonstopmode',
        '-file-line-error',
      },
    }

    -- Quickfix / ergonomics
    vim.g.vimtex_quickfix_mode = 0 -- don't auto-open on warnings
    vim.g.vimtex_quickfix_open_on_warning = 0
    vim.g.vimtex_log_ignore = { 'Underfull', 'Overfull', 'specifier changed to' }
    vim.g.vimtex_fold_enabled = 0
  end,
}
