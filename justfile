# Neovim configuration QA, formatting, behavioral contracts, and startup benchmarks.
# Mirrors career's concurrent `just qa` pattern.

default: qa

export PATH := env('HOME') + '/.local/share/mise/shims:' + env('HOME') + '/.local/share/nvim/mason/bin:/opt/homebrew/bin:' + env('PATH')

[group('quality assurance')]
[doc('Run all Lua & Neovim QA gates concurrently, naming every failure')]
qa:
    #!/usr/bin/env bash
    set -uo pipefail
    names=(fmt-check lint types secrets contracts startup-budget)
    logs=$(mktemp -d "${TMPDIR:-/tmp}/nvim-qa.XXXXXX")
    trap 'rm -rf "$logs"' EXIT
    echo "== nvim qa: ${#names[@]} checks, concurrent (${names[*]}) =="
    pids=()
    for name in "${names[@]}"; do
        just "$name" >"$logs/$name.out" 2>&1 &
        pids+=("$!")
    done
    failed=""
    for i in "${!pids[@]}"; do
        wait "${pids[$i]}" || failed="$failed ${names[$i]}"
    done
    for name in "${names[@]}"; do cat "$logs/$name.out"; echo ""; done
    if [ -n "$failed" ]; then
        echo "QA FAILED:$failed"
        exit 1
    fi
    echo "QA passed: ${names[*]}."

[group('quality assurance')]
[doc('Check Lua formatting with StyLua (.stylua.toml)')]
fmt-check:
    @echo "== stylua --check =="
    stylua --check .

[group('quality assurance')]
[doc('Format all Lua files in place with StyLua')]
fmt:
    @echo "== stylua =="
    stylua .

[group('quality assurance')]
[doc('Lint all Lua files with Selene (selene.toml + neovim.yml)')]
lint:
    @echo "== selene =="
    selene .

[group('quality assurance')]
[doc('Static type & API check with emmylua_check (.emmyrc.json)')]
types:
    #!/usr/bin/env bash
    set -euo pipefail
    echo "== emmylua_check =="
    VIMRUNTIME="$(nvim -i NONE --headless -c 'lua io.write(vim.env.VIMRUNTIME)' +qa 2>/dev/null)"
    export VIMRUNTIME
    emmylua_check --warnings-as-errors .

[group('quality assurance')]
[doc('Offline secret scan with gitleaks')]
secrets:
    @echo "== gitleaks =="
    gitleaks dir --no-banner .

[group('quality assurance')]
[doc('Headless Neovim behavioral contracts (boot, keymaps, lockfile/LSP sync, budgets)')]
contracts:
    @echo "== nvim contracts =="
    nvim -i NONE --headless -c "luafile tests/contracts.lua"

[group('quality assurance')]
[doc('Assert empty headless Neovim median startup stays <= 40ms across 5 runs')]
startup-budget max_ms="40":
    #!/usr/bin/env bash
    set -euo pipefail
    echo "== startup budget (<= {{max_ms}}ms) =="
    python3 -c '
    import re, statistics, subprocess, sys, tempfile
    from pathlib import Path
    max_ms = float(sys.argv[1])
    times = []
    for _ in range(5):
        with tempfile.NamedTemporaryFile(suffix=".log", delete=False) as tf:
            p = tf.name
        subprocess.run(["nvim", "-i", "NONE", "--headless", "--startuptime", p, "+qa"], check=True)
        txt = Path(p).read_text(encoding="utf-8", errors="ignore")
        Path(p).unlink(missing_ok=True)
        for line in txt.splitlines():
            if "NVIM STARTED" in line:
                m = re.match(r"^\s*([0-9.]+)", line)
                if m:
                    times.append(float(m.group(1)))
    med = statistics.median(times)
    print(f"empty startup: median={med:.1f}ms (runs={[round(t,1) for t in times]})")
    if med > max_ms:
        print(f"FAIL: median {med:.1f}ms > budget {max_ms:.1f}ms", file=sys.stderr)
        sys.exit(1)
    ' "{{max_ms}}"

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
