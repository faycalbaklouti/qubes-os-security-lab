# Chunk Q44-G-0167 Audit Summary

- **Chunk**: `Q44-G-0167` (`r44`, class `G`, 420 lines)
- **Files audited**:
  - `qubes-app-linux-split-gpg/src/gpg-server.c` (lines 1-95)
  - `qubes-app-linux-split-gpg/src/multiplex.c` (lines 1-287)
  - `qubes-app-linux-split-gpg/src/multiplex.h` (lines 1-38)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)

## Exact Function Verdict Counts (`LEDGER.tsv`)

| Metric | Count |
|---|---:|
| Total functions | 8 |
| `clean` | 6 |
| `lead` | 2 (forming 1 unified finding in `FINDINGS.md`) |
| `unreachable` | 0 |
| `not-built` | 0 |

### Breakdown by function
- `clean` (6): `gpg-server.c:main`, `multiplex.c:sigchld_handler`, `multiplex.c:sigpipe_handler`, `multiplex.c:setup_sigchld`, `multiplex.c:process_io`, `multiplex.h:<header-defs>`
- `lead` (2 function rows -> 1 finding): `multiplex.c:process_in`, `multiplex.c:process_out`

## Leads Grouped by Confidence (`FINDINGS.md`)

### High confidence (1)
- **`LEAD Q44-G-0167-01`** (`qubes-app-linux-split-gpg/src/multiplex.c:145` in `process_in`, cooperating with `multiplex.c:191` in `process_out`): Permanent VaultVM `gpg-server`/`gpg2` deadlock and VaultVM/dom0 `qrexec-agent`/`qrexec-daemon` slot exhaustion (256 vchan ports) triggered by an authorized Split-GPG client sending `--verify /dev/fd/3 -`, filling `pipes_in[0]` (>64 KB on `fd_num=0`), and disconnecting.

### Medium confidence (0)
- None.

### Low confidence (0)
- None.

## Verification Gate
- `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0167 LEDGER.tsv`: `OK Q44-G-0167 rows=8` (exit code `0`).
