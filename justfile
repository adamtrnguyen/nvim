# Neovim configuration QA, formatting, behavioral contracts, and startup benchmarks.
# Mirrors career's and auto-factory's concurrent `just qa` pattern.

default: qa

export PATH := env('HOME') + '/.local/share/mise/shims:' + env('HOME') + '/.local/share/nvim/mason/bin:/opt/homebrew/bin:' + env('PATH')
qa_jobs := env('NVIM_QA_JOBS', env('RAYON_NUM_THREADS', '4'))

[group('quality assurance')]
[doc('Run all Lua & Neovim QA gates concurrently (uncontended startup budget after static/contract phase), naming every failure')]
qa:
    #!/usr/bin/env bash
    set -uo pipefail
    parallel_names=(fmt-check lint types config-check secrets contracts)
    all_names=("${parallel_names[@]}" startup-budget)
    logs=$(mktemp -d "${TMPDIR:-/tmp}/nvim-qa.XXXXXX")
    trap 'rm -rf "$logs"' EXIT
    echo "== nvim qa: ${#all_names[@]} checks (${parallel_names[*]} concurrent, then startup-budget); output replayed in order =="
    pids=()
    for name in "${parallel_names[@]}"; do
        just "$name" >"$logs/$name.out" 2>&1 &
        pids+=("$!")
    done
    # A string, not an array: macOS /bin/bash 3.2 errors on an empty array under set -u.
    failed=""
    for i in "${!pids[@]}"; do
        wait "${pids[$i]}" || failed="$failed ${parallel_names[$i]}"
    done
    # Run startup-budget after the concurrent batch finishes so wall-clock boot timing
    # does not contend with parallel stylua/selene/emmylua_check/contracts processes.
    just startup-budget >"$logs/startup-budget.out" 2>&1 || failed="$failed startup-budget"
    for name in "${all_names[@]}"; do
        cat "$logs/$name.out"
        echo ""
    done
    if [ -n "$failed" ]; then
        echo "QA FAILED:$failed"
        exit 1
    fi
    echo "QA passed: ${all_names[*]}."

[group('quality assurance')]
[doc('Fast static-only concurrent QA (fmt-check, lint, types, config-check, secrets; skips headless nvim)')]
check-fast:
    #!/usr/bin/env bash
    set -uo pipefail
    names=(fmt-check lint types config-check secrets)
    logs=$(mktemp -d "${TMPDIR:-/tmp}/nvim-fast.XXXXXX")
    trap 'rm -rf "$logs"' EXIT
    echo "== nvim check-fast: ${#names[@]} checks, concurrent (${names[*]}) =="
    pids=()
    for name in "${names[@]}"; do
        just "$name" >"$logs/$name.out" 2>&1 &
        pids+=("$!")
    done
    failed=""
    for i in "${!pids[@]}"; do
        wait "${pids[$i]}" || failed="$failed ${names[$i]}"
    done
    for name in "${names[@]}"; do
        cat "$logs/$name.out"
        echo ""
    done
    if [ -n "$failed" ]; then
        echo "CHECK-FAST FAILED:$failed"
        exit 1
    fi
    echo "check-fast passed: ${names[*]}."

[group('quality assurance')]
[doc('Check Lua formatting with StyLua (.stylua.toml)')]
fmt-check:
    @echo "== stylua --check =="
    stylua --num-threads {{qa_jobs}} --check .

[group('quality assurance')]
[doc('Format all Lua files in place with StyLua (AST-verified)')]
fmt:
    @echo "== stylua =="
    stylua --num-threads {{qa_jobs}} --verify .

[group('quality assurance')]
[doc('Lint all Lua files with Selene (selene.toml + neovim.yml, cyclomatic complexity <= 15)')]
lint:
    @echo "== selene =="
    selene --num-threads {{qa_jobs}} .

[group('quality assurance')]
[doc('Static type & API check with emmylua_check (.emmyrc.json)')]
types:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "== emmylua_check =="
    VIMRUNTIME="$(nvim -u NONE -i NONE --headless -c 'lua io.write(vim.env.VIMRUNTIME)' +qa 2>/dev/null)"
    [ -n "$VIMRUNTIME" ] || { echo "Failed to resolve VIMRUNTIME from nvim" >&2; exit 1; }
    export VIMRUNTIME
    emmylua_check --warnings-as-errors --severity hint .

[group('quality assurance')]
[doc('Validate QA, hook, and lockfile configs offline (selene, prek, JSON, TOML, YAML)')]
config-check:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "== config-check =="
    selene validate-config
    prek validate-config .pre-commit-config.yaml
    jq empty .emmyrc.json lazy-lock.json
    yq eval '.' neovim.yml .pre-commit-config.yaml >/dev/null
    python3 -c '
    import tomllib
    from pathlib import Path
    for name in (".stylua.toml", "selene.toml", ".gitleaks.toml"):
        tomllib.loads(Path(name).read_text(encoding="utf-8"))
    '
    echo "configs ok (selene, prek, JSON, TOML, YAML)"

[group('quality assurance')]
[doc('Offline secret scan with gitleaks (.gitleaks.toml)')]
secrets:
    @echo "== gitleaks =="
    gitleaks dir --no-banner --config .gitleaks.toml .

[group('quality assurance')]
[doc('Headless Neovim behavioral contracts (boot, keymaps, lockfile/LSP sync, budgets)')]
contracts:
    @echo "== nvim contracts =="
    nvim -i NONE --headless -c "luafile tests/contracts.lua"

[group('quality assurance')]
[doc('Assert empty headless Neovim median startup stays <= 40ms across 5 measured runs (1 warmup)')]
startup-budget max_ms=env('NVIM_STARTUP_BUDGET_MS', '40'):
    #!/usr/bin/env bash
    set -euo pipefail
    echo "== startup budget (<= {{max_ms}}ms) =="
    python3 -c '
    import re, statistics, subprocess, sys, tempfile
    from pathlib import Path
    max_ms = float(sys.argv[1])
    times = []
    with tempfile.TemporaryDirectory(prefix="nvim-startup-") as td:
        # 1 discarded warmup run avoids cold-cache skew on run 1.
        subprocess.run(
            ["nvim", "-i", "NONE", "--headless", "+qa"],
            check=True,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
        for idx in range(5):
            log_path = Path(td) / f"run-{idx}.log"
            subprocess.run(
                ["nvim", "-i", "NONE", "--headless", "--startuptime", str(log_path), "+qa"],
                check=True,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            txt = log_path.read_text(encoding="utf-8", errors="ignore")
            for line in txt.splitlines():
                if "NVIM STARTED" in line:
                    m = re.match(r"^\s*([0-9.]+)", line)
                    if m:
                        times.append(float(m.group(1)))
                        break
    if len(times) != 5:
        print(f"FAIL: expected 5 startup timings, got {len(times)}", file=sys.stderr)
        sys.exit(1)
    med = statistics.median(times)
    print(f"empty startup: median={med:.1f}ms (runs={[round(t, 1) for t in times]})")
    if med > max_ms:
        print(f"FAIL: median {med:.1f}ms > budget {max_ms:.1f}ms", file=sys.stderr)
        sys.exit(1)
    ' "{{max_ms}}"

[group('quality assurance')]
[doc('Install prek git hooks (pre-commit + pre-push)')]
hooks-install:
    prek install

[group('benchmark')]
[doc('Profile empty startup, file startup, and eager plugins')]
bench target="init.lua":
    #!/usr/bin/env bash
    set -euo pipefail
    just startup-budget 999
    echo "== eager plugins at boot =="
    nvim -i NONE --headless -c 'lua local l=require("lazy"); local e={}; for _,p in ipairs(l.plugins()) do if p._.loaded then table.insert(e, string.format("%5.2fms  %s", (p._.loaded.time or 0)/1e6, p.name)) end end; table.sort(e, function(a,b) return a>b end); print(table.concat(e, "\n"))' +qa
    echo "== opening {{target}} =="
    tmp=$(mktemp)
    trap 'rm -f "$tmp"' EXIT
    nvim -i NONE --headless --startuptime "$tmp" "{{target}}" +qa
    grep "NVIM STARTED" "$tmp"
