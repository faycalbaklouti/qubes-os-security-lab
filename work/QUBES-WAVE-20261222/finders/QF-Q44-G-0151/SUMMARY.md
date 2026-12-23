# Audit Summary: Chunk Q44-G-0151

- **Chunk:** `Q44-G-0151` (tree `r44`, class `G`, 9 files, 687 lines)
- **Model run:** `gemini/gemini-4-neon (lane.conf: model=ai-gateway/gemini/gemini-4-neon, thinking=xhigh)`

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions:** 17
- **clean:** 16
- **lead:** 1 (`qubes-core-agent-linux/qubes-rpc/qubes-open:<script-main>`, containing 2 distinct security leads)
- **unreachable:** 0
- **not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (2)
1. **LEAD Q44-G-0151-01** (`qubes-core-agent-linux/qubes-rpc/qubes-open:23`) - `xdg-open` ignores `DE=generic` on Xfce (`XDG_CURRENT_DESKTOP=XFCE`) and invokes `exo-open`, executing `Exec=` of `.desktop` files sent via `qubes.OpenInVM` even with `--view-only` and non-executable mode. Status: **already reported** (`QubesOS/qubes-core-agent-linux#715`, open PR, unpatched in `r44` and `r43`).
2. **LEAD Q44-G-0151-02** (`qubes-core-agent-linux/qubes-rpc/qubes-open:25`) - `pidwait -A -f "$1"` passes untrusted `qubes.OpenURL` URLs unescaped as POSIX Extended Regular Expressions matched against all non-ancestor `/proc/<pid>/cmdline` entries, enabling a cross-qube process/argv existence and exit-time oracle (`peer qube -> target AppVM`) as well as persistent hang / DisposableVM auto-shutdown DoS and glibc `regcomp` exhaustion. Status: **new** (present in both `r44` and `r43`; no matches in `history.tsv` or `ref/tracker/`).

### Medium Confidence (0)
- None.

### Low Confidence (0)
- None.

## Non-Security Functional Notes (Recorded in `LEDGER.tsv` / `CHECKLIST.md`)
- `qubes-core-agent-linux/qubes-rpc/qubes-fs-tree-check.c:144`: `bad = !qubes_pure_string_safe_for_display(buf, 0)` overwrites `bad` instead of OR-ing it, dropping an unsafe symlink name flag when the target is safe (fail-closed: `qvm-copy` uses `qubes.Filecopy` and `qfile-unpacker` rejects the file on the receiver).
- `qubes-core-agent-linux/qubes-rpc/qubes-fs-tree-check.c:288`: `dir_fd` is not closed across CLI arguments (local FD leak only on >1024 arguments).
- `qubes-core-agent-linux/qubes-rpc/qopen-in-vm.c:94`: `%.248s.XXXXXX` truncates the full path rather than the basename (already documented in `ref/tracker/proofs/QubesOS__qubes-core-agent-linux__qopen-in-vm-long-path/`).
- `qubes-core-agent-linux/qubes-rpc/qubes.DetachPciDevice:4`: lacks defense-in-depth BDF validation on `$dev`, gated by dom0-only default-deny policy.
