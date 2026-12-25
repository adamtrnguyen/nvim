-- Headless Neovim behavioral contract suite (`just contracts`).
-- Tests real runtime & structural invariants static linters cannot see:
--   1. Startup & boot hygiene (eager budget, lazy toolchains, providers, options, clean lifecycle)
--   2. Keymap invariants (single-key & <leader> prefix collisions, cross-spec dupes, which-key groups, desc coverage, core wiring)
--   3. Lazy lockfile & plugin spec integrity (zero spec notifs, no orphaned specs, valid 40-hex SHAs, installed dirs)
--   4. No broken requires & syntax/asset integrity (parse all Lua files, resolve static require targets, templates/LuaSnip)
--   5. LSP spec integrity & behavioral contracts (bidirectional sync, blink capabilities, capability guards, repo_venv + ty/basedpyright XOR + conform)
--   6. Core runtime wiring & leftover hygiene (`Snacks.picker`, `oil.nvim`, no kickstart leftovers)

local failures = {}

---@param name string
---@param ok boolean
---@param detail? string
local function check(name, ok, detail)
  if ok then
    io.write(string.format('  [PASS] %s\n', name))
  else
    io.write(string.format('  [FAIL] %s: %s\n', name, detail or 'failed'))
    table.insert(failures, name .. ': ' .. (detail or 'failed'))
  end
end

---@param lhs string
---@return string
local function norm_lhs(lhs)
  local expanded = lhs:gsub('<[Ll][Ee][Aa][Dd][Ee][Rr]>', vim.g.mapleader or '\\')
  expanded = expanded:gsub('<[Ll][Oo][Cc][Aa][Ll][Ll][Ee][Aa][Dd][Ee][Rr]>', vim.g.maplocalleader or '\\')
  local keycode = vim.keycode(expanded)
  return keycode
end

---@param mode string
---@param lhs string
---@return boolean
local function has_map(mode, lhs)
  local m = vim.fn.maparg(lhs, mode, false, true)
  return m ~= nil and not vim.tbl_isempty(m)
end

---@param root string
---@param subdirs string[]
---@return string[]
local function collect_lua_files(root, subdirs)
  local files = { vim.fs.joinpath(root, 'init.lua') }
  for _, sub in ipairs(subdirs) do
    local base = vim.fs.joinpath(root, sub)
    if vim.uv.fs_stat(base) then
      for rel, kind in vim.fs.dir(base, { depth = 10 }) do
        if kind == 'file' and rel:sub(-4) == '.lua' then
          table.insert(files, vim.fs.joinpath(base, rel))
        end
      end
    end
  end
  table.sort(files)
  return files
end

---@param path string
---@param content string
---@param mode integer
local function write_fixture_file(path, content, mode)
  vim.fn.mkdir(vim.fs.dirname(path), 'p')
  vim.fn.writefile(vim.split(content, '\n', { plain = true }), path)
  vim.uv.fs_chmod(path, mode)
end

local config_root = vim.fn.stdpath 'config'
local lazy = require 'lazy'
local lazy_cfg = require 'lazy.core.config'

-- =============================================================================
-- 1. Startup & boot hygiene (measured BEFORE lazy lifecycle events)
-- =============================================================================

local eager = {}
for _, p in ipairs(lazy.plugins()) do
  if p._.loaded then
    table.insert(eager, p.name)
  end
end
table.sort(eager)
local MAX_EAGER = 9
check(
  string.format('eager plugin budget (%d <= %d)', #eager, MAX_EAGER),
  #eager <= MAX_EAGER,
  string.format('loaded %d plugins at boot: %s', #eager, table.concat(eager, ', '))
)

local MUST_STAY_LAZY = {
  'mason.nvim',
  'mason-tool-installer.nvim',
  'blink.cmp',
  'LuaSnip',
  'conform.nvim',
  'gitsigns.nvim',
  'grug-far.nvim',
  'trouble.nvim',
  'diffview-plus.nvim',
  'competitest.nvim',
  'leetcode.nvim',
  'claudecode.nvim',
  'sidekick.nvim',
  'lean.nvim',
  'texpresso.vim',
  'harpoon',
  'flash.nvim',
  'yazi.nvim',
  'hardtime.nvim',
  'guess-indent.nvim',
  'nui.nvim',
  'which-key.nvim',
  'todo-comments.nvim',
}
local unexpectedly_eager = {}
for _, name in ipairs(MUST_STAY_LAZY) do
  local p = lazy_cfg.plugins[name]
  if p and p._.loaded then
    table.insert(unexpectedly_eager, name)
  end
end
check('heavy/deferred toolchains stay lazy at boot', #unexpectedly_eager == 0, 'loaded eagerly: ' .. table.concat(unexpectedly_eager, ', '))

local enabled_providers = {}
for _, provider in ipairs { 'python3', 'ruby', 'perl', 'node' } do
  if vim.g['loaded_' .. provider .. '_provider'] ~= 0 then
    table.insert(enabled_providers, provider)
  end
end
check('unused language providers disabled', #enabled_providers == 0, 'not disabled: ' .. table.concat(enabled_providers, ', '))

check(
  'leader keys, netrw suppression, and core boot options',
  vim.g.mapleader == ' '
    and vim.g.maplocalleader == ' '
    and vim.g.loaded_netrwPlugin == 1
    and vim.o.timeoutlen <= 300
    and vim.o.undofile == true
    and vim.o.autoread == true
    and vim.o.synmaxcol == 500
    and (not vim.env.TMUX or vim.o.termsync == false)
    and vim.g.colors_name == 'catppuccin-mocha',
  string.format(
    'leader=%q localleader=%q netrw=%s timeoutlen=%d undofile=%s autoread=%s synmaxcol=%d colors=%s',
    tostring(vim.g.mapleader),
    tostring(vim.g.maplocalleader),
    tostring(vim.g.loaded_netrwPlugin),
    vim.o.timeoutlen,
    tostring(vim.o.undofile),
    tostring(vim.o.autoread),
    vim.o.synmaxcol,
    tostring(vim.g.colors_name)
  )
)

check(
  'lean.nvim configures vim.g.lean_config (non-deprecated init)',
  type(vim.g.lean_config) == 'table' and vim.g.lean_config.mappings == true,
  'vim.g.lean_config = ' .. vim.inspect(vim.g.lean_config)
)

-- Trigger lazy lifecycle events before inspecting runtime maps, LSPs, and snippets
vim.api.nvim_exec_autocmds('User', { pattern = 'VeryLazy' })
vim.api.nvim_exec_autocmds('VimEnter', {})
vim.api.nvim_exec_autocmds('BufReadPre', {})
vim.api.nvim_exec_autocmds('InsertEnter', {})
check('zero boot / lifecycle event errors', vim.v.errmsg == '', 'v:errmsg = ' .. vim.v.errmsg)

local missing_event_loads = {}
for _, name in ipairs { 'which-key.nvim', 'hardtime.nvim', 'todo-comments.nvim', 'guess-indent.nvim', 'mason.nvim', 'blink.cmp', 'LuaSnip' } do
  local p = lazy_cfg.plugins[name]
  if not (p and p._.loaded) then
    table.insert(missing_event_loads, name)
  end
end
check('event-triggered core plugins load cleanly', #missing_event_loads == 0, 'not loaded: ' .. table.concat(missing_event_loads, ', '))

-- =============================================================================
-- 2. Keymaps & collision invariants
-- =============================================================================

-- 2a. Single-key prefix collision guard (n, x, o)
---@type table<string, table<string, boolean>>
local ALLOWED_PREFIX_SINGLES = {
  n = { [' '] = true, g = true, z = true, ['['] = true, [']'] = true, ['<'] = true, ['"'] = true, ["'"] = true, ['`'] = true },
  x = { [' '] = true, g = true, z = true, ['['] = true, [']'] = true, ['<'] = true, a = true, i = true },
  o = { [' '] = true, g = true, z = true, ['['] = true, [']'] = true, ['<'] = true, a = true, i = true },
}

local single_collisions = {}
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
        table.insert(single_collisions, string.format('[%s] %q (%s) shadowed by %q (%s)', mode, first, singles[first], lhs, m.desc or m.rhs or '<callback>'))
      end
    end
  end
end
check('zero single-key prefix collisions (n/x/o)', #single_collisions == 0, table.concat(single_collisions, '; '))

-- 2b. <leader> multi-key prefix collision guard & desc coverage (n, x, o, v)
local leader = vim.g.mapleader
local leader_collisions = {}
local leader_missing_desc = {}
for _, mode in ipairs { 'n', 'x', 'o', 'v' } do
  ---@type table<string, string>
  local leader_maps = {}
  for _, m in ipairs(vim.api.nvim_get_keymap(mode)) do
    local lhs = m.lhs
    if lhs and lhs:sub(1, #leader) == leader then
      local label = m.desc or m.rhs or '<callback>'
      leader_maps[lhs] = label
      if not m.desc or m.desc == '' then
        table.insert(leader_missing_desc, string.format('[%s] %q', mode, lhs))
      end
    end
  end
  for a, desc_a in pairs(leader_maps) do
    for b, desc_b in pairs(leader_maps) do
      if #b > #a and b:sub(1, #a) == a then
        table.insert(leader_collisions, string.format('[%s] %q (%s) prefix of %q (%s)', mode, a, desc_a, b, desc_b))
      end
    end
  end
end
table.sort(leader_collisions)
table.sort(leader_missing_desc)
check('zero <leader> prefix collisions (n/x/o/v)', #leader_collisions == 0, table.concat(leader_collisions, '; '))
check('all <leader> keymaps have non-empty desc (n/x/o/v)', #leader_missing_desc == 0, table.concat(leader_missing_desc, ', '))

-- 2c. which-key group prefixes are never shadowed by leaf normal-mode keymaps
local ok_wk, wk_spec_mod = pcall(require, 'plugins.ui.which_key')
local wk_collisions = {}
if ok_wk and type(wk_spec_mod) == 'table' and type(wk_spec_mod.opts) == 'table' and type(wk_spec_mod.opts.spec) == 'table' then
  for _, entry in ipairs(wk_spec_mod.opts.spec) do
    if type(entry) == 'table' and type(entry[1]) == 'string' and entry.group then
      local lhs = norm_lhs(entry[1])
      if has_map('n', lhs) then
        table.insert(wk_collisions, string.format('%s (%s)', entry[1], tostring(entry.group)))
      end
    end
  end
end
check('no which-key group prefix shadowed by leaf normal map', #wk_collisions == 0, table.concat(wk_collisions, ', '))

-- 2d. Core traversal, editing, diagnostic, and tool keymap wiring
local CORE_MAPS = {
  { 'n', 's', 'Flash jump (n)' },
  { 'x', 's', 'Flash jump (x)' },
  { 'o', 's', 'Flash jump (o)' },
  { 'o', 'r', 'Flash remote (o)' },
  { 'n', 'gsa', 'mini.surround add' },
  { 'n', 'gsd', 'mini.surround delete' },
  { 'n', 'gsr', 'mini.surround replace' },
  { 'n', '-', 'Oil parent directory' },
  { 'n', ' -', 'Yazi (<leader>-)' },
  { 'n', '  ', 'Snacks Smart Find (<leader><leader>)' },
  { 'n', ' sf', 'Snacks files (<leader>sf)' },
  { 'n', ' sg', 'Snacks grep (<leader>sg)' },
  { 'n', ' sb', 'Snacks buffers (<leader>sb)' },
  { 'n', ' sR', 'GrugFar (<leader>sR)' },
  { 'n', ' sA', 'GrugFar ast-grep (<leader>sA)' },
  { 'n', ' u', 'Undotree (<leader>u)' },
  { 'n', ' f', 'Conform format (<leader>f)' },
  { 'n', ' q', 'Diagnostic loclist (<leader>q)' },
  { 'n', ']e', 'Next error' },
  { 'n', '[e', 'Prev error' },
  { 'n', ']w', 'Next warning' },
  { 'n', '[w', 'Prev warning' },
  { 't', '<Esc><Esc>', 'Exit terminal mode' },
  { 'n', '<C-h>', 'TmuxNavigateLeft (n)' },
  { 'n', '<C-j>', 'TmuxNavigateDown (n)' },
  { 'n', '<C-k>', 'TmuxNavigateUp (n)' },
  { 'n', '<C-l>', 'TmuxNavigateRight (n)' },
  { 't', '<C-h>', 'TmuxNavigateLeft (t)' },
  { 'n', ' xx', 'Trouble diagnostics (<leader>xx)' },
  { 'n', ' gd', 'DiffviewOpen (<leader>gd)' },
  { 'n', ' a', 'Harpoon add (<leader>a)' },
  { 'i', '<Tab>', 'LuaSnip expand/jump (<Tab>)' },
  { 'i', '<S-Tab>', 'LuaSnip jump prev (<S-Tab>)' },
  { 'i', '<C-f>', 'LuaSnip next choice (<C-f>)' },
}
local missing_maps = {}
for _, item in ipairs(CORE_MAPS) do
  if not has_map(item[1], item[2]) then
    table.insert(missing_maps, string.format('[%s] %s (%s)', item[1], item[2], item[3]))
  end
end
check(string.format('core keymaps wired (%d/%d)', #CORE_MAPS - #missing_maps, #CORE_MAPS), #missing_maps == 0, 'missing: ' .. table.concat(missing_maps, ', '))

-- =============================================================================
-- 3. Plugin spec & lazy-lock.json integrity
-- =============================================================================

local spec_notifs = (lazy_cfg.spec and lazy_cfg.spec.notifs) or {}
check('zero lazy.nvim spec errors or warnings', #spec_notifs == 0, vim.inspect(spec_notifs))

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

-- Walk every lua/plugins/**/*.lua file: must load cleanly, return valid specs, be imported,
-- avoid duplicate primary specs, and avoid duplicate cross-spec (mode, lhs) keys.
local plugin_root = vim.fs.joinpath(config_root, 'lua', 'plugins')
local spec_errors = {}
local orphan_specs = {}
local dup_primary_specs = {}
local dup_spec_keys = {}
local primary_owners = {}
local spec_key_owners = {}
local lean_has_deprecated_setup = false

local plugin_files = {}
for rel, kind in vim.fs.dir(plugin_root, { depth = 10 }) do
  if kind == 'file' and rel:sub(-4) == '.lua' then
    table.insert(plugin_files, rel)
  end
end
table.sort(plugin_files)

for _, rel in ipairs(plugin_files) do
  local mod = 'plugins.' .. rel:sub(1, -5):gsub('/', '.')
  local ok_spec, raw = pcall(require, mod)
  if not ok_spec or type(raw) ~= 'table' then
    table.insert(spec_errors, string.format('%s: %s', mod, tostring(raw)))
  else
    local specs = type(raw[1]) == 'table' and raw or { raw }
    for _, sp in ipairs(specs) do
      local repo = sp[1]
      local name = sp.name or (type(repo) == 'string' and repo:match '[^/]+$') or (type(sp.dir) == 'string' and vim.fs.basename(sp.dir))
      if type(name) ~= 'string' or name == '' then
        table.insert(spec_errors, mod .. ': missing plugin repo/[1]/name')
      else
        if not registered[name] then
          table.insert(orphan_specs, string.format('%s (%s)', name, mod))
        end
        if not sp.optional then
          if primary_owners[name] then
            table.insert(dup_primary_specs, string.format('%s (%s vs %s)', name, primary_owners[name], mod))
          else
            primary_owners[name] = mod
          end
        end
        if name == 'lean.nvim' and (sp.opts ~= nil or sp.config ~= nil) then
          lean_has_deprecated_setup = true
        end
      end

      local keys = sp.keys
      if type(keys) == 'function' then
        local ok_keys, evaluated = pcall(keys)
        if not ok_keys then
          table.insert(spec_errors, string.format('%s keys(): %s', mod, tostring(evaluated)))
          keys = nil
        else
          keys = evaluated
        end
      end
      if type(keys) == 'table' then
        for _, k in ipairs(keys) do
          if type(k) == 'table' and type(k[1]) == 'string' then
            local modes = k.mode or 'n'
            if type(modes) == 'string' then
              modes = modes == '' and { 'n', 'x', 'o' } or { modes }
            end
            local nk = norm_lhs(k[1])
            for _, mode in ipairs(modes) do
              local key_id = mode .. ':' .. nk
              if spec_key_owners[key_id] then
                table.insert(dup_spec_keys, string.format('[%s] %s (%s vs %s)', mode, k[1], spec_key_owners[key_id], mod))
              else
                spec_key_owners[key_id] = mod
              end
            end
          end
        end
      end
    end
  end
end

check(string.format('all %d lua/plugins/**/*.lua specs load cleanly', #plugin_files), #spec_errors == 0, table.concat(spec_errors, '; '))
check('all lua/plugins/**/*.lua specs imported by init.lua', #orphan_specs == 0, 'unimported: ' .. table.concat(orphan_specs, ', '))
check('zero duplicate primary plugin spec declarations', #dup_primary_specs == 0, table.concat(dup_primary_specs, '; '))
check('zero duplicate (mode, lhs) plugin spec keys', #dup_spec_keys == 0, table.concat(dup_spec_keys, '; '))

-- Also guard against <leader> prefix collisions across declared plugin spec keys
local spec_leader_collisions = {}
for key_a, owner_a in pairs(spec_key_owners) do
  local mode_a, lhs_a = key_a:match '^([^:]+):(.*)$'
  if lhs_a and lhs_a:sub(1, #leader) == leader then
    for key_b, owner_b in pairs(spec_key_owners) do
      local mode_b, lhs_b = key_b:match '^([^:]+):(.*)$'
      if mode_b == mode_a and lhs_b and #lhs_b > #lhs_a and lhs_b:sub(1, #lhs_a) == lhs_a then
        table.insert(spec_leader_collisions, string.format('[%s] %q (%s) prefix of %q (%s)', mode_a, lhs_a, owner_a, lhs_b, owner_b))
      end
    end
  end
end
table.sort(spec_leader_collisions)
check('zero <leader> prefix collisions across plugin spec keys', #spec_leader_collisions == 0, table.concat(spec_leader_collisions, '; '))

check('lean.nvim spec omits deprecated opts/config setup', not lean_has_deprecated_setup, 'lean.nvim should use vim.g.lean_config only')

local missing_plugin_dirs = {}
for name, p in pairs(lazy_cfg.plugins) do
  if type(p.dir) ~= 'string' or not vim.uv.fs_stat(p.dir) then
    table.insert(missing_plugin_dirs, name)
  end
end
table.sort(missing_plugin_dirs)
check('all active plugins exist on disk', #missing_plugin_dirs == 0, 'missing dirs: ' .. table.concat(missing_plugin_dirs, ', '))

-- Lockfile schema & bidirectional sync
local lock_path = vim.fs.joinpath(config_root, 'lazy-lock.json')
local lock_raw = table.concat(vim.fn.readfile(lock_path), '\n')
local ok_lock, lock = pcall(vim.json.decode, lock_raw)
check('lazy-lock.json decodes as non-empty JSON table', ok_lock and type(lock) == 'table' and next(lock) ~= nil, tostring(lock))

if ok_lock and type(lock) == 'table' then
  local bad_lock_entries = {}
  local orphan_lock = {}
  for name, entry in pairs(lock) do
    local valid = type(entry) == 'table'
      and type(entry.branch) == 'string'
      and entry.branch ~= ''
      and type(entry.commit) == 'string'
      and #entry.commit == 40
      and entry.commit:match '^[0-9a-f]+$' ~= nil
    if not valid then
      table.insert(bad_lock_entries, name)
    end
    if not registered[name] then
      table.insert(orphan_lock, name)
    end
  end
  table.sort(bad_lock_entries)
  table.sort(orphan_lock)
  check('all lazy-lock.json pins have valid branch + 40-hex commit', #bad_lock_entries == 0, 'invalid pins: ' .. table.concat(bad_lock_entries, ', '))
  check('lazy-lock.json has no orphaned plugins', #orphan_lock == 0, 'orphans: ' .. table.concat(orphan_lock, ', '))

  local missing_lock = {}
  for name, _ in pairs(registered) do
    if not lock[name] then
      table.insert(missing_lock, name)
    end
  end
  table.sort(missing_lock)
  check('all registered plugins pinned in lazy-lock.json', #missing_lock == 0, 'unpinned: ' .. table.concat(missing_lock, ', '))
end

-- =============================================================================
-- 4. No broken requires, syntax parse check & asset integrity
-- =============================================================================

local all_lua_files = collect_lua_files(config_root, { 'lua', 'lsp', 'LuaSnip' })
local parse_errors = {}
for _, path in ipairs(all_lua_files) do
  local chunk, err = loadfile(path)
  if not chunk then
    table.insert(parse_errors, string.format('%s: %s', path, tostring(err)))
  end
end
check(string.format('all %d config Lua files parse cleanly', #all_lua_files), #parse_errors == 0, table.concat(parse_errors, '; '))

-- Resolve every literal require('...') / pcall(require, '...') across init.lua, lua/, lsp/, LuaSnip/
local plugin_dirs = { vim.fs.joinpath(vim.fn.stdpath 'data', 'lazy', 'lazy.nvim') }
for _, p in pairs(lazy_cfg.plugins) do
  if type(p.dir) == 'string' then
    table.insert(plugin_dirs, p.dir)
  end
end
if lazy_cfg.spec and lazy_cfg.spec.disabled then
  for _, p in pairs(lazy_cfg.spec.disabled) do
    if type(p.dir) == 'string' then
      table.insert(plugin_dirs, p.dir)
    end
  end
end

---@param mod string
---@return boolean
local function can_resolve_module(mod)
  if package.loaded[mod] ~= nil or package.preload[mod] ~= nil then
    return true
  end
  local found = vim.loader.find(mod)
  if found and #found > 0 then
    return true
  end
  local rel = mod:gsub('%.', '/')
  for _, dir in ipairs(plugin_dirs) do
    if vim.uv.fs_stat(vim.fs.joinpath(dir, 'lua', rel .. '.lua')) or vim.uv.fs_stat(vim.fs.joinpath(dir, 'lua', rel, 'init.lua')) then
      return true
    end
  end
  return false
end

local unresolved_requires = {}
---@type table<string, boolean>
local checked_modules = {}
for _, path in ipairs(all_lua_files) do
  local src = table.concat(vim.fn.readfile(path), '\n')
  -- Strip block comments and line comments before scanning require literals
  src = src:gsub('%-%-%[%[.-%]%]', '')
  for line in (src .. '\n'):gmatch '(.-)\n' do
    local code = ' ' .. line:gsub('%-%-.*$', '')
    for mod in code:gmatch '[^%w_]require%s*%(?%s*[\'"]([%w%._%-]+)[\'"]' do
      checked_modules[mod] = true
      if not can_resolve_module(mod) then
        table.insert(unresolved_requires, string.format('%s -> %s', vim.fs.basename(path), mod))
      end
    end
    for mod in code:gmatch 'pcall%s*%(%s*require%s*,%s*[\'"]([%w%._%-]+)[\'"]' do
      checked_modules[mod] = true
      if not can_resolve_module(mod) then
        table.insert(unresolved_requires, string.format('%s -> %s', vim.fs.basename(path), mod))
      end
    end
  end
end

-- Also verify blink.cmp custom source provider modules resolve cleanly
local ok_blink_spec, blink_spec = pcall(require, 'plugins.coding.blink')
if ok_blink_spec and type(blink_spec) == 'table' and type(blink_spec.opts) == 'table' then
  local providers = blink_spec.opts.sources and blink_spec.opts.sources.providers or {}
  for pname, pcfg in pairs(providers) do
    if type(pcfg) == 'table' and type(pcfg.module) == 'string' then
      checked_modules[pcfg.module] = true
      if not can_resolve_module(pcfg.module) then
        table.insert(unresolved_requires, string.format('blink.providers.%s -> %s', pname, pcfg.module))
      end
    end
  end
end

local checked_mod_count = 0
for _ in pairs(checked_modules) do
  checked_mod_count = checked_mod_count + 1
end
table.sort(unresolved_requires)
check(
  string.format('zero broken require/module targets (%d distinct checked)', checked_mod_count),
  #unresolved_requires == 0,
  table.concat(unresolved_requires, ', ')
)

check('competitest template templates/cp.cpp exists', vim.fn.filereadable(vim.fs.joinpath(config_root, 'templates', 'cp.cpp')) == 1, 'missing templates/cp.cpp')

local ok_ls, luasnip = pcall(require, 'luasnip')
local tex_snippets = ok_ls and type(luasnip) == 'table' and luasnip.get_snippets 'tex' or {}
check('LuaSnip loads custom tex snippets', ok_ls and type(tex_snippets) == 'table' and #tex_snippets > 0, 'tex snippet count = ' .. tostring(#tex_snippets))

-- =============================================================================
-- 5. LSP spec integrity & behavioral contracts
-- =============================================================================

local lsp_dir = vim.fs.joinpath(config_root, 'lsp')
---@type table<string, boolean>
local lsp_files = {}
local disabled_lsps = {}
local bad_lsp_specs = {}
---@type table<string, table>
local loaded_lsp_specs = {}

for name, kind in vim.fs.dir(lsp_dir) do
  if kind == 'file' and name:sub(-4) == '.lua' then
    local server = name:sub(1, -5)
    lsp_files[server] = true
    if not vim.lsp.is_enabled(server) then
      table.insert(disabled_lsps, server)
    end

    local path = vim.fs.joinpath(lsp_dir, name)
    local ok_lsp, spec = pcall(dofile, path)
    if not ok_lsp or type(spec) ~= 'table' then
      table.insert(bad_lsp_specs, string.format('%s: dofile failed (%s)', server, tostring(spec)))
    else
      loaded_lsp_specs[server] = spec
      local cmd_ok = type(spec.cmd) == 'function' or (type(spec.cmd) == 'table' and type(spec.cmd[1]) == 'string' and spec.cmd[1] ~= '')
      local ft_ok = type(spec.filetypes) == 'table' and #spec.filetypes > 0
      if ft_ok then
        for _, ft in ipairs(spec.filetypes) do
          if type(ft) ~= 'string' or ft == '' then
            ft_ok = false
            break
          end
        end
      end
      local opt_ok = (spec.root_markers == nil or type(spec.root_markers) == 'table')
        and (spec.root_dir == nil or type(spec.root_dir) == 'function')
        and (spec.on_attach == nil or type(spec.on_attach) == 'function')
        and (spec.settings == nil or type(spec.settings) == 'table')
        and (spec.init_options == nil or type(spec.init_options) == 'table')
      local rt_ok = type(vim.lsp.config[server]) == 'table'
      if not (cmd_ok and ft_ok and opt_ok and rt_ok) then
        table.insert(
          bad_lsp_specs,
          string.format('%s: cmd_ok=%s ft_ok=%s opt_ok=%s rt_ok=%s', server, tostring(cmd_ok), tostring(ft_ok), tostring(opt_ok), tostring(rt_ok))
        )
      end
    end
  end
end

local enabled_without_file = {}
for server, _ in pairs(vim.lsp._enabled_configs or {}) do
  if not lsp_files[server] then
    table.insert(enabled_without_file, server)
  end
end

table.sort(disabled_lsps)
table.sort(enabled_without_file)
table.sort(bad_lsp_specs)
check('all lsp/*.lua servers enabled in lsp_setup', #disabled_lsps == 0, 'unenabled: ' .. table.concat(disabled_lsps, ', '))
check('all enabled LSP servers backed by lsp/*.lua', #enabled_without_file == 0, 'missing files: ' .. table.concat(enabled_without_file, ', '))
check('all lsp/*.lua specs have valid schema & runtime config', #bad_lsp_specs == 0, table.concat(bad_lsp_specs, '; '))

local global_lsp_cfg = vim.lsp.config['*']
check(
  'blink.cmp registered global LSP capabilities on vim.lsp.config["*"]',
  type(global_lsp_cfg) == 'table' and type(global_lsp_cfg.capabilities) == 'table',
  'vim.lsp.config["*"] = ' .. type(global_lsp_cfg)
)

-- LSP capability-guard behavioral contracts using minimal fake clients
for _, server in ipairs { 'ts_ls', 'yamlls' } do
  local spec = loaded_lsp_specs[server]
  local fake_client = {
    server_capabilities = {
      documentFormattingProvider = true,
      documentRangeFormattingProvider = true,
    },
  }
  if spec and type(spec.on_attach) == 'function' then
    spec.on_attach(fake_client, 0)
  end
  check(
    string.format('lsp/%s.lua disables LSP formatting capabilities on attach', server),
    fake_client.server_capabilities.documentFormattingProvider == false and fake_client.server_capabilities.documentRangeFormattingProvider == false,
    vim.inspect(fake_client.server_capabilities)
  )
end

do
  local ruff_spec = loaded_lsp_specs.ruff
  local fake_ruff = { server_capabilities = { hoverProvider = true } }
  if ruff_spec and type(ruff_spec.on_attach) == 'function' then
    ruff_spec.on_attach(fake_ruff, 0)
  end
  check('lsp/ruff.lua disables hoverProvider on attach', fake_ruff.server_capabilities.hoverProvider == false, vim.inspect(fake_ruff.server_capabilities))
end

-- LspAttach buffer-local keymap wiring contract
do
  local lsp_buf = vim.api.nvim_create_buf(false, true)
  local ok_attach, attach_err = pcall(vim.api.nvim_exec_autocmds, 'LspAttach', {
    buffer = lsp_buf,
    data = { client_id = 999999 },
  })
  local buf_maps = {}
  for _, m in ipairs(vim.api.nvim_buf_get_keymap(lsp_buf, 'n')) do
    buf_maps[m.lhs] = m.desc or ''
  end
  local missing_lsp_maps = {}
  for _, lhs in ipairs { 'grd', 'gri', 'gO', 'gW', 'grt' } do
    if not buf_maps[lhs] then
      table.insert(missing_lsp_maps, lhs)
    end
  end
  vim.api.nvim_buf_delete(lsp_buf, { force = true })
  check(
    'LspAttach binds buffer-local picker navigation keymaps',
    ok_attach and #missing_lsp_maps == 0,
    not ok_attach and tostring(attach_err) or ('missing: ' .. table.concat(missing_lsp_maps, ', '))
  )
end

-- repo_venv, ty vs basedpyright mutual exclusion (XOR), and conform behavioral contracts
local ok_venv, repo_venv = pcall(require, 'repo_venv')
check(
  'lua/repo_venv.lua exports find, find_for_buf, and lsp_cmd',
  ok_venv
    and type(repo_venv) == 'table'
    and type(repo_venv.find) == 'function'
    and type(repo_venv.find_for_buf) == 'function'
    and type(repo_venv.lsp_cmd) == 'function',
  tostring(repo_venv)
)

if ok_venv and type(repo_venv) == 'table' then
  check('repo_venv.find returns nil for nil/empty dir', repo_venv.find(nil, 'ruff') == nil and repo_venv.find('', 'ruff') == nil)

  local tmp_base = vim.fn.tempname()
  vim.fn.mkdir(tmp_base, 'p')
  local tmp_real = vim.uv.fs_realpath(tmp_base) or tmp_base
  local created_bufs = {}

  ---@param file_path string
  ---@param ft string
  ---@return integer
  local function make_buf(file_path, ft)
    local buf = vim.api.nvim_create_buf(false, false)
    vim.api.nvim_buf_set_name(buf, file_path)
    vim.bo[buf].filetype = ft
    table.insert(created_bufs, buf)
    return buf
  end

  ---@param spec table?
  ---@param buf integer
  ---@return string?
  local function resolve_root_dir(spec, buf)
    local resolved = nil
    if spec and type(spec.root_dir) == 'function' then
      spec.root_dir(buf, function(dir)
        resolved = dir
      end)
    end
    return resolved
  end

  local MODE_FILE = 0x1a4 -- 0644
  local MODE_EXEC = 0x1ed -- 0755

  local ok_fixture, fixture_err = pcall(function()
    -- Fixture 1: repo with executable .venv/bin/{ty,ruff} and a nested empty .venv
    local ty_repo = vim.fs.joinpath(tmp_real, 'ty_repo')
    local ty_bin = vim.fs.joinpath(ty_repo, '.venv', 'bin', 'ty')
    local ruff_bin = vim.fs.joinpath(ty_repo, '.venv', 'bin', 'ruff')
    local nested_dir = vim.fs.joinpath(ty_repo, 'nested')
    local nested_py = vim.fs.joinpath(nested_dir, 'mod.py')
    write_fixture_file(vim.fs.joinpath(ty_repo, 'pyproject.toml'), '[project]\nname = "demo"\n', MODE_FILE)
    write_fixture_file(ty_bin, '#!/bin/sh\nexit 0\n', MODE_EXEC)
    write_fixture_file(ruff_bin, '#!/bin/sh\nexit 0\n', MODE_EXEC)
    vim.fn.mkdir(vim.fs.joinpath(nested_dir, '.venv', 'bin'), 'p')
    write_fixture_file(nested_py, 'x = 1\n', MODE_FILE)

    -- Fixture 2: repo with non-executable .venv/bin/ty (must be ignored)
    local nonexec_repo = vim.fs.joinpath(tmp_real, 'nonexec_repo')
    local nonexec_py = vim.fs.joinpath(nonexec_repo, 'mod.py')
    write_fixture_file(vim.fs.joinpath(nonexec_repo, 'pyproject.toml'), '[project]\nname = "nonexec"\n', MODE_FILE)
    write_fixture_file(vim.fs.joinpath(nonexec_repo, '.venv', 'bin', 'ty'), '#!/bin/sh\nexit 0\n', MODE_FILE)
    write_fixture_file(nonexec_py, 'x = 1\n', MODE_FILE)

    -- Fixture 3: plain Python repo with no .venv
    local plain_repo = vim.fs.joinpath(tmp_real, 'plain_repo')
    local plain_py = vim.fs.joinpath(plain_repo, 'mod.py')
    write_fixture_file(vim.fs.joinpath(plain_repo, 'pyproject.toml'), '[project]\nname = "plain"\n', MODE_FILE)
    write_fixture_file(plain_py, 'x = 1\n', MODE_FILE)

    check(
      'repo_venv.find skips empty nested .venv and resolves ancestor executable',
      repo_venv.find(nested_dir, 'ty') == ty_bin and repo_venv.find(nested_dir, 'ruff') == ruff_bin,
      string.format('got ty=%s ruff=%s', tostring(repo_venv.find(nested_dir, 'ty')), tostring(repo_venv.find(nested_dir, 'ruff')))
    )
    check(
      'repo_venv.find ignores non-executable binaries and missing .venv',
      repo_venv.find(nonexec_repo, 'ty') == nil and repo_venv.find(plain_repo, 'ty') == nil,
      string.format('nonexec=%s plain=%s', tostring(repo_venv.find(nonexec_repo, 'ty')), tostring(repo_venv.find(plain_repo, 'ty')))
    )

    local ty_buf = make_buf(nested_py, 'python')
    local nonexec_buf = make_buf(nonexec_py, 'python')
    local plain_buf = make_buf(plain_py, 'python')
    local c_buf = make_buf(vim.fs.joinpath(plain_repo, 'main.c'), 'c')

    check('repo_venv.find_for_buf resolves executable from buffer path', repo_venv.find_for_buf(ty_buf, 'ty') == ty_bin)

    local ty_spec = loaded_lsp_specs.ty
    local bp_spec = loaded_lsp_specs.basedpyright
    local ty_on_ty = resolve_root_dir(ty_spec, ty_buf)
    local bp_on_ty = resolve_root_dir(bp_spec, ty_buf)
    local ty_on_nonexec = resolve_root_dir(ty_spec, nonexec_buf)
    local bp_on_nonexec = resolve_root_dir(bp_spec, nonexec_buf)
    local ty_on_plain = resolve_root_dir(ty_spec, plain_buf)
    local bp_on_plain = resolve_root_dir(bp_spec, plain_buf)

    check(
      'ty vs basedpyright strict mutual exclusion (XOR) across Python repos',
      ty_on_ty == ty_repo and bp_on_ty == nil and ty_on_nonexec == nil and bp_on_nonexec == nonexec_repo and ty_on_plain == nil and bp_on_plain == plain_repo,
      string.format(
        'ty_repo=(ty=%s, bp=%s) nonexec=(ty=%s, bp=%s) plain=(ty=%s, bp=%s)',
        tostring(ty_on_ty),
        tostring(bp_on_ty),
        tostring(ty_on_nonexec),
        tostring(bp_on_nonexec),
        tostring(ty_on_plain),
        tostring(bp_on_plain)
      )
    )

    local ok_conform, conform_spec = pcall(require, 'plugins.coding.conform')
    if ok_conform and type(conform_spec) == 'table' and type(conform_spec.opts) == 'table' then
      local ruff_cmd = conform_spec.opts.formatters.ruff_format.command
      local fos = conform_spec.opts.format_on_save
      local py_fos = fos(plain_buf)
      check(
        'conform.lua resolves repo .venv ruff and disables C format_on_save',
        ruff_cmd(nil, { dirname = nested_dir }) == ruff_bin
          and ruff_cmd(nil, { dirname = plain_repo }) == 'ruff'
          and fos(c_buf) == nil
          and type(py_fos) == 'table'
          and py_fos.lsp_format == 'fallback',
        string.format(
          'ruff_in=%s ruff_out=%s c_fos=%s',
          tostring(ruff_cmd(nil, { dirname = nested_dir })),
          tostring(ruff_cmd(nil, { dirname = plain_repo })),
          tostring(fos(c_buf))
        )
      )
    end
  end)

  for _, buf in ipairs(created_bufs) do
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end
  vim.fn.delete(tmp_base, 'rf')
  if not ok_fixture then
    check('repo_venv / LSP XOR / conform fixture execution', false, tostring(fixture_err))
  end
end

-- =============================================================================
-- 6. Core runtime wiring & leftover hygiene
-- =============================================================================

check(
  'Snacks.picker runtime API available',
  type(Snacks) == 'table'
    and type(Snacks.picker) == 'table'
    and type(Snacks.picker.smart) == 'function'
    and type(Snacks.picker.files) == 'function'
    and type(Snacks.picker.grep) == 'function',
  'Snacks.picker = ' .. type(Snacks and Snacks.picker)
)

local ok_oil, oil = pcall(require, 'oil')
check('oil.nvim loads cleanly', ok_oil and type(oil) == 'table' and type(oil.open) == 'function', tostring(oil))
if ok_oil and type(oil) == 'table' then
  oil.open(config_root)
  vim.wait(1000, function()
    return vim.bo.filetype == 'oil' and vim.api.nvim_buf_line_count(0) > 2
  end, 20)
  check('oil.nvim populates directory buffer', vim.bo.filetype == 'oil' and vim.api.nvim_buf_line_count(0) > 2, 'ft=' .. vim.bo.filetype)
end

check('no leftover doc/kickstart.txt', vim.fn.filereadable(vim.fs.joinpath(config_root, 'doc', 'kickstart.txt')) == 0, 'doc/kickstart.txt still exists')

if #failures > 0 then
  io.write(string.format('\nCONTRACTS FAILED (%d):\n  - %s\n', #failures, table.concat(failures, '\n  - ')))
  vim.cmd 'cquit 1'
end

io.write '\nAll Neovim contracts passed.\n'
vim.cmd 'qa!'
