# Summary for Chunk Q44-G-0148

- **Chunk:** `Q44-G-0148` (`r44`, class `G`, 664 lines, 5 files in `qubes-core-agent-linux/package-managers/`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **Ledger check:** `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0148 LEDGER.tsv` -> `OK Q44-G-0148 rows=22` (exit code `0`)

## Function Counts

| Category | Count |
| --- | ---: |
| Total functions | 22 |
| Clean | 20 |
| Lead | 1 |
| Unreachable | 1 |
| Not-built | 0 |

## Leads Grouped by Confidence

### High
- None

### Medium
- **LEAD Q44-G-0148-01** (`qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:140`): `DownloadCommand.run` emits `os.path.join(mirror, pkg.location.lstrip('/'))` without newline/leading-dash sanitization or default HTTP/HTTPS scheme filtering into `qvm-template-repo-query`'s `curl` loop (which lacks `--` and `--proto`), and crashes with `NameError: name 'urllib' is not defined` at line 146 whenever `--urlprotocols` is supplied. Identical in `r43` and `r44`.

### Low
- None

## Notable Non-Security / Reliability Observations
- `qubes-core-agent-linux/package-managers/dnf-plugin-downloadurl.py:124-132`: `DownloadCommand.run.schemes_filter` is dead unreachable code referencing unbound variables (`schemes`, `location`, `urllib`).
- `qubes-core-agent-linux/package-managers/qubes-download-dom0-updates-init.sh:36-38`: Missing `set -e` combined with trailing `exit 0` masks `cp -r` / `rpm --rebuilddb` failures from `qubes-download-dom0-updates.sh:96-100`.
- `qubes-core-agent-linux/package-managers/qubes-download-dom0-updates.sh:113-128`: `--check-only` treats any `$UPDATE_CMD` exit code other than `1` or `100` (e.g., `127`, `137`, `200`) as "No new updates available" (exit `0`).
