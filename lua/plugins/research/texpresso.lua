---Append fallback directories to PATH only when absent so mise shims stay ahead.
---@param dirs string[]
local function ensure_path_dirs(dirs)
  local parts = vim.split(vim.env.PATH or '', ':', { plain = true, trimempty = true })
  local present = {}
  for _, dir in ipairs(parts) do
    present[dir] = true
  end
  for _, dir in ipairs(dirs) do
    if not present[dir] then
      table.insert(parts, dir)
    end
  end
  vim.env.PATH = table.concat(parts, ':')
end

---Stop any running texpresso channels and wait for their on_exit callbacks.
---@return boolean stopped
local function stop_texpresso_jobs()
  local jobs = {}
  for _, channel in ipairs(vim.api.nvim_list_chans()) do
    if channel.argv and vim.fs.basename(channel.argv[1]) == 'texpresso' then
      vim.fn.jobstop(channel.id)
      table.insert(jobs, channel.id)
    end
  end
  for _, status in ipairs(vim.fn.jobwait(jobs, 2000)) do
    if status == -1 then
      vim.notify('TeXpresso is still stopping; try again shortly.', vim.log.levels.WARN)
      return false
    end
  end
  return true
end

---@param texpresso table
local function reload_tex_buffers(texpresso)
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == 'tex' then
      texpresso.reload(buf)
    end
  end
end

return {
  'let-def/texpresso.vim',
  ft = { 'tex' },
  config = function()
    ensure_path_dirs { '/opt/homebrew/bin', '/usr/local/bin' }

    local texpresso = require 'texpresso'
    local launch = texpresso.launch
    texpresso.launch = function(args)
      args = vim.deepcopy(#args > 0 and args or texpresso.last_args)
      if #args == 0 then
        return launch(args)
      end
      -- The TeX Live provider can select doc/ examples instead of real packages.
      if not vim.tbl_contains(args, '-tectonic') and not vim.tbl_contains(args, '-texlive') then
        table.insert(args, 1, '-tectonic')
      end
      if not stop_texpresso_jobs() then
        return
      end

      launch(args)
      -- Include unsaved text immediately instead of waiting for the next edit.
      reload_tex_buffers(texpresso)
    end

    vim.keymap.set('n', '<leader>tp', function()
      local file = vim.api.nvim_buf_get_name(0)
      local root = vim.fs.root(file, { '.latexmkrc', 'latexmkrc', '.git' }) or vim.fs.dirname(file)
      texpresso.launch { '-I', root, file }
    end, { desc = 'TeXpresso preview' })

    vim.api.nvim_create_autocmd('FileType', {
      group = vim.api.nvim_create_augroup('TeXpressoWorkingDirectory', { clear = true }),
      pattern = 'tex',
      callback = function()
        vim.cmd 'silent! lcd %:p:h'
      end,
    })
  end,
}
