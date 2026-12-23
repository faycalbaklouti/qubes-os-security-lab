# Audit Summary — Chunk Q44-G-0142

- **Chunk**: `Q44-G-0142` (`tree r44`, class `G`, 138 lines)
- **Files reviewed**:
  - `qubes-core-admin/qvm-tools/qvm-console-dispvm:1-52` (52 lines, 2 functions: `<script-main>`, `print_usage`)
  - `qubes-core-admin/qvm-tools/qvm-sync-clock:1-86` (86 lines, 1 function: `main`)
- **r43 comparison**: Both files are byte-for-byte identical in `r43` and `r44`.
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)

| Metric | Count |
|---|---|
| Total functions | 3 |
| `clean` | 2 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

(`ledger_check.py Q44-G-0142 LEDGER.tsv`: `OK Q44-G-0142 rows=3`)

## Leads Grouped by Confidence (`FINDINGS.md`: 2 leads total)

### High confidence (1)
- **LEAD Q44-G-0142-01** (`qubes-core-admin/qvm-tools/qvm-sync-clock:44`): Compromised `clockvm` (`sys-net`) can hang dom0 `qvm-sync-clock` indefinitely (unbounded `p.stdout.read(36)`, unbounded `p.wait()` in `Popen.__exit__()`, and unconsumed `p.stderr` pipe buffer) and leak dom0 `qrexec-client` processes and 33 `xen_gntalloc` grant pages per stalled call. **Duplicate status**: already reported and open (unfixed in `r44`/`r43`) as `QubesOS/qubes-issues#11373`, `QubesOS/qubes-core-admin#1016`, and `ADV:61`.

### Medium confidence (1)
- **LEAD Q44-G-0142-02** (`qubes-core-admin/qvm-tools/qvm-sync-clock:69`): Unbounded backward (to hardcoded `2022-07-10T17:08:32`) and far-future (up to `9999-12-31`, no upper/step bound) clock jumps from `clockvm` (`sys-net`) are written directly to dom0 `CLOCK_REALTIME` and persisted to the hardware RTC via `/sbin/hwclock --systohc`, stalling `qubes/firewall.py` temporary firewall rule expiration (`expire=...`) for >4 years across reboots or persistently breaking TLS/GPG/updates. **Duplicate status**: new.

### Low confidence (0)
- None.
