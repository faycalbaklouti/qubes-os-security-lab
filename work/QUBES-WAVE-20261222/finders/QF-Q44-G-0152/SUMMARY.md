# Audit Summary — Chunk Q44-G-0152

- **Chunk:** `Q44-G-0152` (`r44`, class `G`, `qubes-core-agent-linux/qubes-rpc/`, 30 files, 686 lines)
- **Model:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger verification:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0152 LEDGER.tsv` -> `OK Q44-G-0152 rows=31`

## Function Counts

| Category | Count |
|---|---:|
| Total functions | 31 |
| `clean` | 27 |
| `lead` | 3 |
| `unreachable` | 0 |
| `not-built` | 1 |

(`not-built`: `qubes-core-agent-linux/qubes-rpc/qubes.SyncNtpClock:<script-main>` — not installed by `qubes-rpc/Makefile`, `core-agent.spec.in`, or `debian/qubes-core-agent.install`, and unreferenced in `r44`.)

## Leads Grouped by Confidence

### High confidence (2)
1. **LEAD Q44-G-0152-01** (`qubes-core-agent-linux/qubes-rpc/qubes.GetImageRGBA:12`) — **New** (identical in `r43`). Unvalidated `${filename%:*}` GraphicsMagick coder prefix (`msl:-`, `mvg:-`, `x:`, `text:`, delegates), unrestricted local readable path access (`[ -r "${filename}" ]` without checking `QREXEC_REMOTE_DOMAIN` for `dom0`), missing `--` option terminators on `gm`/`rsvg-convert`, and unbounded `/tmp` temp-file leaks under `set -e` without `trap`. Exposed to peer VMs via `90-default.policy:42` (`qubes.GetImageRGBA * @anyvm @anyvm ask`).
2. **LEAD Q44-G-0152-03** (`qubes-core-agent-linux/qubes-rpc/qubes.StartApp:24`) — **Known / duplicate of `ADV:01`, still unfixed** (identical in `r43`). `qubes_db.read("/hash-app-dispvm/" + arg_hash) == arg` compares `bytes` (`qubesdb.c:104`) against `str`, always returning `False` and bypassing `service.app-dispvm.<id>` DisposableVM redirection for desktop IDs longer than 37 characters (plus sibling fail-closed `is not None` bug at line 29).

### Medium confidence (1)
1. **LEAD Q44-G-0152-02** (`qubes-core-agent-linux/qubes-rpc/qubes.RestoreById:40`) — **New** (identical in `r43`). Exposed to untrusted `@tag:backup-restore-mgmt` DispVM via `85-admin-backup-restore.policy:29`; echoes registered `$backup_location` path/command raw on `stderr` back to the untrusted caller (lines 40, 56) and lacks `EXIT` trap cleanup under `set -e` in command mode (lines 3, 54-75), allowing leaked `/tmp` FIFO directories and hung background retrieval commands on `E2BIG`/early failure (and breaking EPIPE handling at line 72).

### Low confidence (0)
- None.
