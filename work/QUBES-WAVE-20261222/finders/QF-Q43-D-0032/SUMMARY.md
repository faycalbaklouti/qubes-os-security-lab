# Audit Summary — Q43-D-0032

- **Chunk:** `Q43-D-0032` (`r43`, class `R43D`, 370 lines)
- **Files:** `qubes-linux-utils/qrexec-lib/libqubes-rpc-filecopy.h:1-118`, `qubes-linux-utils/qrexec-lib/pack.c:1-252`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Verdict Counts

| Category | Count |
| --- | ---: |
| Total functions | 13 |
| `clean` | 12 |
| `lead` | 1 |
| `unreachable` | 0 |
| `not-built` | 0 |

## Leads by Confidence

- **High (1):**
  - `LEAD Q43-D-0032-01` (`qubes-linux-utils/qrexec-lib/pack.c:55`, `sanitize_remote_filename`): Incomplete remote-filename denylist allows `<`, `>`, `&`, and `'` into `dom0` (`qfile-dom0-agent`) and source-VM (`gui-fatal.c:45-46`) `zenity` (missing `--no-markup`) and `kdialog --sorry` dialogs, enabling Pango/Qt UI spoofing, `&#10;` newline injection, clickable `<a href='...'>` links, and `dom0` Pango 1.56.3 `CVE-2026-147323` `SIGABRT`. Present in both `r43` and `r44`; previously recorded internally in `ref/tracker/` (Finding 03) but not submitted or fixed upstream.
- **Medium (0):** none
- **Low (0):** none

## Ledger Gate

- `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0032 LEDGER.tsv` -> `OK Q43-D-0032 rows=13` (exit 0)
