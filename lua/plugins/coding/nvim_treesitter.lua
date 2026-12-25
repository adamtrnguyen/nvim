-- Highlight, edit, and navigate code (`main` branch: parser/query installer only;
-- highlighting and indent are enabled per buffer below).
-- Needs the `tree-sitter` CLI (0.26.1+) and a C compiler on PATH.
local BASE_PARSERS = {
  'bash',
  'c',
  'cpp',
  'diff',
  'html',
  'lua',
  'luadoc',
  'markdown',
  'markdown_inline',
  'query',
  'vim',
  'vimdoc',
  'python',
}

---@param buf integer
---@param lang string
local function attach_treesitter(buf, lang)
  -- The buffer can be gone by the time an install finishes.
  if not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  if not vim.treesitter.language.add(lang) then
    return
  end
  vim.treesitter.start(buf, lang)
  -- Use treesitter indent only where the language ships an indent query.
  if vim.treesitter.query.get(lang, 'indents') then
    vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
  end
end

return {
  'nvim-treesitter/nvim-treesitter',
  branch = 'main',
  lazy = false, -- upstream: "This plugin does not support lazy-loading."
  build = ':TSUpdate',
  config = function()
    local ts = require 'nvim-treesitter'

    -- Defer base-parser check off the synchronous empty-startup path.
    vim.schedule(function()
      ts.install(BASE_PARSERS)
    end)

    ---@type string[]?
    local available
    vim.api.nvim_create_autocmd('FileType', {
      group = vim.api.nvim_create_augroup('treesitter-attach', { clear = true }),
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(args.match)
        if not lang then
          return
        end
        -- LaTeX highlighting belongs to VimTeX, which uses regex syntax. init.lua
        -- runs `syntax manual`, so that has to be switched on per buffer.
        if lang == 'latex' then
          vim.bo[args.buf].syntax = 'ON'
          return
        end

        available = available or ts.get_available()
        if not vim.tbl_contains(ts.get_installed 'parsers', lang) and vim.tbl_contains(available, lang) then
          -- Install a missing parser the first time its filetype is opened.
          ts.install(lang):await(function()
            attach_treesitter(args.buf, lang)
          end)
        else
          attach_treesitter(args.buf, lang)
        end
      end,
    })
  end,
}
