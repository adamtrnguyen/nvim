---@param path string
---@return string?
local function format_lock(path)
  local ok, data = pcall(vim.fn.readfile, path)
  if not ok then
    return nil
  end
  local port = vim.fn.fnamemodify(path, ':t:r')
  local parsed_ok, parsed = pcall(vim.json.decode, table.concat(data, '\n'))
  if not parsed_ok then
    return ('port=%s  (unparseable lock)'):format(port)
  end
  local ws = parsed.workspaceFolders and table.concat(parsed.workspaceFolders, ', ') or '?'
  return ('port=%s  ide=%s  pid=%s  ws=%s'):format(port, parsed.ideName or '?', parsed.pid or '?', ws)
end

local function show_bridge_status()
  local locks = vim.fn.glob(vim.fn.expand '~/.claude/ide/*.lock', false, true)
  if #locks == 0 then
    vim.notify('No Claude IDE bridge running. Try <leader>cr.', vim.log.levels.WARN)
    return
  end
  local lines = {}
  for _, path in ipairs(locks) do
    local entry = format_lock(path)
    if entry then
      table.insert(lines, entry)
    end
  end
  vim.notify(table.concat(lines, '\n'), vim.log.levels.INFO, { title = 'Claude IDE bridge' })
end

return {
  'coder/claudecode.nvim',
  event = 'VeryLazy',
  opts = {
    auto_start = true,
    track_selection = true,
    terminal = {
      provider = 'none',
    },
    diff_opts = {
      layout = 'vertical',
    },
  },
  keys = {
    { '<leader>cs', '<cmd>ClaudeCodeSend<cr>', mode = 'v', desc = 'Send selection to Claude' },
    { '<leader>cb', '<cmd>ClaudeCodeAdd %<cr>', desc = 'Add buffer to Claude' },
    { '<leader>ca', '<cmd>ClaudeCodeDiffAccept<cr>', desc = 'Accept Claude diff' },
    { '<leader>cd', '<cmd>ClaudeCodeDiffDeny<cr>', desc = 'Deny Claude diff' },
    { '<leader>cr', '<cmd>ClaudeCodeStart<cr>', desc = 'Restart Claude bridge server' },
    { '<leader>c?', show_bridge_status, desc = 'Show Claude bridge status' },
  },
}
