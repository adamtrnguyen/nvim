# Neovim Configuration

Personal Neovim **0.13+** configuration — organized by domain, fast-booting (~22ms empty), and gated by a concurrent `just qa` suite matching the Python/Rust QA workflow (`stylua`, `selene`, `emmylua_check`, `gitleaks`, and headless Neovim contract tests).

## Operate

```bash
just qa           # concurrent: fmt-check, lint (selene), types (emmylua_check), secrets, contracts
just fmt          # format all Lua with stylua
just contracts    # headless Neovim boot, keymap collision, lockfile/LSP sync, and startup budget checks
just bench        # measure startup time (empty + file) and eager plugin breakdown
```

## Layout

```text
~/.config/nvim/
├── init.lua                 # Core options, keymaps, autocmds, lazy.nvim partition imports
├── justfile                 # Concurrent QA, formatting, contracts, and perf benchmarks
├── .stylua.toml             # StyLua formatting rules
├── .emmyrc.json             # EmmyLua / LuaCATS static typechecking config ($VIMRUNTIME + LuaJIT)
├── selene.toml + neovim.yml # Fast Rust Lua linting + Neovim globals stdlib
├── lsp/                     # Native Neovim 0.11+ LSP server definitions (repo .venv preferred)
├── LuaSnip/                 # Custom Lua snippets
├── templates/               # Competitive programming templates
├── tests/
│   └── contracts.lua        # Headless Neovim behavioral invariant suite
└── lua/
    ├── repo_venv.lua        # Resolves repo-pinned .venv/bin/<tool> (ty, ruff, ast-grep)
    └── plugins/
        ├── navigation/      # snacks, flash, oil, yazi, harpoon, grug_far, vim_tmux_navigator
        ├── coding/          # lsp_setup, blink, lua_snip, conform, nvim_treesitter, treesitter_context, lazy_dev, guess_indent, mini, trouble, todo_comments
        ├── git/             # gitsigns, diffview
        ├── ai/              # claudecode, sidekick
        ├── ui/              # catppuccin, which_key, hardtime, runner
        ├── leetcode/        # competitest, leetcode, vim_be_good
        └── research/        # lean, obsidian, texpresso, vimtex
```

Comment out any `{ import = 'plugins.<group>' }` line in `init.lua` to toggle an entire partition.

## Core Traversal Keybinds

| Key | Action |
|---|---|
| `<leader><leader>` | Smart Find (`Snacks.picker.smart`: frecency across buffers, recent, files) |
| `<leader>sf` / `<leader>sb` / `<leader>sg` | Files / Open buffers / Live grep (`<a-s>` or `Esc`+`s` Flash-jumps rows inside any picker) |
| `s` / `S` / `r` (op) | `flash.nvim` jump (0ms delay; `mini.surround` uses `gs*`: `gsa`, `gsd`, `gsr`) |
| `-` / `<leader>-` | `oil.nvim` parent dir buffer / `yazi.nvim` floating TUI |
| `<leader>sR` / `<leader>sA` | `grug-far.nvim` (`rg` / `ast-grep` structural search & replace) |
| `grd` / `gri` / `grt` / `grr` / `gO` / `gW` | LSP def / impl / type def / refs / document symbols / workspace symbols |
| `<leader>u` | Built-in `:Undotree` |

## Performance & Design Notes

- **Providers disabled** (`python3`, `ruby`, `perl`, `node`): saves ~5–10ms each; all plugins are Lua/Rust.
- **Treesitter-only highlighting** (`syntax manual`, `synmaxcol = 500`): avoids double-highlighting; `vimtex` re-enables regex syntax for `.tex` buffers only.
- **Lazy-loaded toolchain**: `lsp_setup` (`mason` + `blink.cmp`), `LuaSnip`, `gitsigns`, `leetcode`, and `grug-far` load on demand; `vimtex` stays eager so Skim `:VimtexInverseSearch` works globally.
- **Repo-pinned Python & AST tools**: `lua/repo_venv.lua` resolves `.venv/bin/{ty,ruff,ast-grep}` ahead of Mason so editor diagnostics, formatting, and `grug-far` match the repo's gate.
- **`termsync = false` inside tmux** (`tmux/tmux#5617`) and `snacks.bigfile` enabled for multi-MB files.

## External Requirements

- Neovim `0.13+` (`vim.hl.hl_op`, `vim._core.ui2`, native fs-watcher `autoread`)
- `git`, `ripgrep`, `fd`, `tree-sitter` CLI (`0.26.1+`), C compiler, Nerd Font
- QA tools: `just`, `stylua` (Mason or PATH), `selene`, `emmylua_check` (`brew install selene emmylua_ls`), `gitleaks`
