# Audit Summary — Chunk Q44-G-0162

- **Chunk:** `Q44-G-0162` (`trees/r44`, class `G`, 461 lines across 4 files in `qubes-desktop-linux-common`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Files audited:**
  - `qubes-desktop-linux-common/qubesappmenus/qubes.RemoveAppMenusFor` (`1-15`)
  - `qubes-desktop-linux-common/qubesappmenus/qubes.SyncAppMenus` (`1-9`)
  - `qubes-desktop-linux-common/qubesappmenus/qubes.UpdateAppMenusFor` (`1-15`)
  - `qubes-desktop-linux-common/qubesappmenus/receive.py` (`1-422`)

## Function Counts (`LEDGER.tsv`)
- **Total functions:** 10
- **Clean:** 8
- **Lead:** 2 (`get_appmenus`, `process_appmenus_templates` — producing 3 distinct leads in `FINDINGS.md`)
- **Unreachable:** 0
- **Not-built:** 0

## Leads Grouped by Confidence (`FINDINGS.md`)

### High Confidence (2)
1. **`LEAD Q44-G-0162-01`** (`qubes-desktop-linux-common/qubesappmenus/receive.py:131`, **NEW**): Quadratic O(N^2) ReDoS in `ignore_rx` and `line_rx.search()` (~19.9–21.7 ms/line, ~33–36 minutes of 100% CPU per 99,999-line call) combined with 4x UCS-4 RAM amplification via UTF-8 `sys.stdin.readline(1024)` (~394 MiB buffered per call) and missing concurrency limits lets any unprivileged qube (`qubes.SyncAppMenus * @anyvm dom0 allow`) starve CPUs and OOM `dom0`. Present identically in `r43`.
2. **`LEAD Q44-G-0162-02`** (`qubes-desktop-linux-common/qubesappmenus/receive.py:332`, **already documented in tracker as `DOM0-BOM-07` / `entry-points-2026-12-17.md`, no upstream issue/PR filed yet**): Unbounded `dom0` disk exhaustion via uncapped `qubes.SyncAppMenus` icon downloads (up to 16.8 MB per `2048x2048` PNG saved before entry validation, stale PNGs never deleted from `apps.tempicons`, and auto-cleanup DispVMs not skipped in `main()`). Present identically in `r43`.

### Medium Confidence (1)
3. **`LEAD Q44-G-0162-03`** (`qubes-desktop-linux-common/qubesappmenus/receive.py:140`, **NEW**): Pipe deadlock in `get_appmenus(vm)` pull path (`p.wait()` called before `p.stdout.close()`, unread `p.stderr=PIPE`, unclosed `p.stdin=PIPE`), allowing an untrusted VM to hang `dom0` `qvm-sync-appmenus <vm>` / `template-postinstall` whenever stdout exceeds 100,000 lines or stderr exceeds 64 KiB (with a sibling unread-`p.stderr` pattern in `qubesimgconverter.Image.get_from_vm`). Present identically in `r43`.

### Low Confidence (0)
- None.
