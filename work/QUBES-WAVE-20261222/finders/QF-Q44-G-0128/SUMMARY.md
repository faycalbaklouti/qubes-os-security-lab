# Audit Summary - Chunk Q44-G-0128

- **Chunk:** `Q44-G-0128` (`r44`, class `G`, 656 lines)
- **Files:**
  - `qubes-core-admin/qubes/tools/qmemmand.py:1-344`
  - `qubes-core-admin/qubes/tools/qubesd.py:1-113`
  - `qubes-core-admin/qubes/tools/qubesd_query.py:1-199`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (thinking: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0128 LEDGER.tsv` -> `OK Q44-G-0128 rows=15` (exit code `0`)

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 15 |
| `clean` | 13 |
| `lead` | 2 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads Grouped by Confidence

### High Confidence (1)
- **LEAD Q44-G-0128-01** (`qubes-core-admin/qubes/tools/qmemmand.py:146`, `XSWatcher.meminfo_changed`): Unbounded guest XenStore `memory/meminfo` digits (>=306 digits) poison `dom.mem_used` and cause persistent `OverflowError` DoS in global `do_balance()` and `do_balloon()` / VM starts because `meminfo_changed()` catches and logs the error without rolling back `dom.mem_used`. (Already documented in tracker `ADV:06`, still unfixed upstream in both `r44` and `r43`; availability-only DoS.)

### Medium Confidence (1)
- **LEAD Q44-G-0128-02** (`qubes-core-admin/qubes/tools/qmemmand.py:171`, `XSWatcher.watch_loop`): Unthrottled single-threaded XenStore watch loop processes every guest write to `memory/meminfo` (and subnodes) synchronously under `GLOBAL_LOCK` without event coalescing or per-domain rate limiting, enabling watch-queue backlog ahead of `@introduceDomain`/`@releaseDomain`, `GLOBAL_LOCK` starvation against `QMemmanReqHandler.handle` (`qubesd` VM starts/reboots), and dom0 CPU/syslog amplification. (New; present in both `r44` and `r43`; availability-only DoS.)

### Low Confidence (0)
- None.

## Notes on Clean Files
- `qubes-core-admin/qubes/tools/qubesd.py` (3/3 clean): Dom0 daemon entrypoint setting up restricted `root:qubes` Unix API sockets with `--debug` disabled by default and scrubbing `NOTIFY_SOCKET` before serving.
- `qubes-core-admin/qubes/tools/qubesd_query.py` (4/4 clean): Strictly bounds guest stdin payload reads (`<= 65536` bytes or unbuffered printable ASCII `--single-line`), frames header + NUL + payload safely ahead of `QubesDaemonProtocol`, and checks reply status byte fail-closed. Missing `--` in the out-of-chunk wrapper `qubes-rpc/admin.vm.volume.Import` was traced and confirmed non-exploitable.
