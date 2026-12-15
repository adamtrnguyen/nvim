-- Headless Neovim behavioral contract suite (`just contracts`).
-- Tests real runtime invariants static linters cannot see:
--   1. Clean boot + VeryLazy with zero errors
--   2. Eager-plugin startup budget
--   3. Zero single-char keymap prefix collisions (prevents timeoutlen stalls like `s` vs `sa`)
--   4. Lazy lockfile <-> registered plugin spec sync (zero orphaned plugins)
--   5. `lsp/<name>.lua` <-> `vim.lsp.enable(...)` sync
--   6. Core wiring contracts (`oil.nvim`, `grug-far`, `repo_venv`, `snacks.picker`, `which-key`)

local failures = {}

local function check(name, ok, detail)
  if ok then
    io.write(string.format('  [PASS] %s\n', name))
  else
    io.write(string.format('  [FAIL] %s: %s\n', name, detail or 'failed'))
    table.insert(failures, name .. ': ' .. (detail or 'failed'))
  end
end

local config_root = vim.fn.stdpath 'config'

-- 1. Eager startup plugin budget (measured BEFORE VeryLazy / BufReadPre)
local lazy = require 'lazy'
local eager = {}
for _, p in ipairs(lazy.plugins()) do
  if p._.loaded then
    table.insert(eager, p.name)
  end
end
table.sort(eager)
local MAX_EAGER = 12
check(
  string.format('eager plugin budget (%d <= %d)', #eager, MAX_EAGER),
  #eager <= MAX_EAGER,
  string.format('loaded %d plugins at boot: %s', #eager, table.concat(eager, ', '))
)

-- Trigger VeryLazy so lazy keymaps/plugins register before inspecting maps
vim.api.nvim_exec_autocmds('User', { pattern = 'VeryLazy' })
check('zero boot / VeryLazy errors', vim.v.errmsg == '', 'v:errmsg = ' .. vim.v.errmsg)

-- 2. Single-key prefix collision guard (n, x, o)
-- Any single-char mapping (like `s` for flash.nvim) that shares its prefix with a longer
-- mapping (like `sa`/`sd`) hijacks target keys and triggers `timeoutlen` latency.
---@type table<string, table<string, boolean>>
local ALLOWED_PREFIX_SINGLES = {
  n = { [' '] = true, g = true, z = true, ['['] = true, [']'] = true, ['<'] = true, ['"'] = true, ["'"] = true, ['`'] = true },
  x = { [' '] = true, g = true, z = true, ['['] = true, [']'] = true, ['<'] = true, a = true, i = true },
  o = { [' '] = true, g = true, z = true, ['['] = true, [']'] = true, ['<'] = true, a = true, i = true },
}

local collisions = {}
for _, mode in ipairs { 'n', 'x', 'o' } do
  local maps = vim.api.nvim_get_keymap(mode)
  local allowed = ALLOWED_PREFIX_SINGLES[mode]
  ---@type table<string, string?>
  local singles = {}
  for _, m in ipairs(maps) do
    local lhs = m.lhs
    if lhs and #lhs == 1 and not allowed[lhs] then
      singles[lhs] = m.desc or m.rhs or '<callback>'
    end
  end
  for _, m in ipairs(maps) do
    local lhs = m.lhs
    if lhs and #lhs > 1 then
      local first = lhs:sub(1, 1)
      if singles[first] then
        table.insert(collisions, string.format('[%s] %q (%s) shadowed by %q (%s)', mode, first, singles[first], lhs, m.desc or m.rhs or '<callback>'))
      end
    end
  end
end
check('zero single-key prefix collisions (n/x/o)', #collisions == 0, table.concat(collisions, '; '))

-- 3. Lockfile <-> registered lazy plugin sync (includes cond=false specs via lazy.core.config)
local lock_path = vim.fs.joinpath(config_root, 'lazy-lock.json')
local lock_raw = table.concat(vim.fn.readfile(lock_path), '\n')
---@type table<string, table>
local lock = vim.json.decode(lock_raw)
local lazy_cfg = require 'lazy.core.config'
---@type table<string, boolean>
local registered = { ['lazy.nvim'] = true }
for name, _ in pairs(lazy_cfg.plugins) do
  registered[name] = true
end
if lazy_cfg.spec and lazy_cfg.spec.disabled then
  for name, _ in pairs(lazy_cfg.spec.disabled) do
    registered[name] = true
  end
end

local orphan_lock = {}
for name, _ in pairs(lock) do
  if not registered[name] then
    table.insert(orphan_lock, name)
  end
end
table.sort(orphan_lock)
check('lazy-lock.json has no orphaned plugins', #orphan_lock == 0, 'orphans: ' .. table.concat(orphan_lock, ', '))

local missing_lock = {}
for name, _ in pairs(registered) do
  if not lock[name] then
    table.insert(missing_lock, name)
  end
end
table.sort(missing_lock)
check('all registered plugins pinned in lazy-lock.json', #missing_lock == 0, 'unpinned: ' .. table.concat(missing_lock, ', '))

-- 4. Every lsp/<name>.lua matches an enabled LSP server (after BufReadPre loads lsp_setup)
vim.api.nvim_exec_autocmds('BufReadPre', {})
local lsp_dir = vim.fs.joinpath(config_root, 'lsp')
local disabled_lsps = {}
for name, kind in vim.fs.dir(lsp_dir) do
  if kind == 'file' and name:sub(-4) == '.lua' then
    local server = name:sub(1, -5)
    if not vim.lsp.is_enabled(server) then
      table.insert(disabled_lsps, server)
    end
  end
end
table.sort(disabled_lsps)
check('all lsp/*.lua servers enabled in lsp_setup', #disabled_lsps == 0, 'unenabled: ' .. table.concat(disabled_lsps, ', '))

-- 5. Core traversal wiring invariants
local function has_map(mode, lhs)
  local m = vim.fn.maparg(lhs, mode, false, true)
  return m ~= nil and not vim.tbl_isempty(m)
end

check('`s` mapped to Flash in Normal mode', has_map('n', 's'), 'missing normal `s`')
check('`gsa` mapped to mini.surround', has_map('n', 'gsa'), 'missing `gsa`')
check('`-` mapped to Oil', has_map('n', '-'), 'missing `-`')
check('`<leader>-` mapped to Yazi', has_map('n', ' -'), 'missing `<leader>-`')
check('`<leader><leader>` mapped to Smart Find', has_map('n', '  '), 'missing `<leader><leader>`')
check('`<leader>sR` mapped to GrugFar', has_map('n', ' sR'), 'missing `<leader>sR`')
check('`<leader>sA` mapped to GrugFar ast-grep', has_map('n', ' sA'), 'missing `<leader>sA`')
check('`<leader>u` mapped to Undotree', has_map('n', ' u'), 'missing `<leader>u`')

local ok_venv, repo_venv = pcall(require, 'repo_venv')
check('lua/repo_venv.lua loads cleanly', ok_venv and type(repo_venv) == 'table' and type(repo_venv.find) == 'function', tostring(repo_venv))

-- 6. Oil directory handling contract
local ok_oil, oil = pcall(require, 'oil')
check('oil.nvim loads cleanly', ok_oil and type(oil) == 'table' and type(oil.open) == 'function', tostring(oil))
if ok_oil and type(oil) == 'table' then
  oil.open(config_root)
  vim.wait(1000, function()
    return vim.bo.filetype == 'oil' and vim.api.nvim_buf_line_count(0) > 2
  end, 20)
  check('oil.nvim populates directory buffer', vim.bo.filetype == 'oil' and vim.api.nvim_buf_line_count(0) > 2, 'ft=' .. vim.bo.filetype)
end

-- 7. No stale Kickstart leftovers
check('no leftover doc/kickstart.txt', vim.fn.filereadable(vim.fs.joinpath(config_root, 'doc', 'kickstart.txt')) == 0, 'doc/kickstart.txt still exists')

if #failures > 0 then
  io.write(string.format('\nCONTRACTS FAILED (%d):\n  - %s\n', #failures, table.concat(failures, '\n  - ')))
  vim.cmd 'cquit 1'
end

io.write '\nAll Neovim contracts passed.\n'
vim.cmd 'qa!'
