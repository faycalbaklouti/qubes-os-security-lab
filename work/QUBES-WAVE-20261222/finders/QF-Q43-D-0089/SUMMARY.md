# Summary: Q43-D-0089

- **Chunk**: `Q43-D-0089` (`r43`, class `R43D`, `qubes-core-admin/qvm-tools/qubes-hcl-report:1-473`, 473 lines)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0089 LEDGER.tsv` -> `OK` (exit 0)

## Function Counts
- Total functions: `1`
- Clean: `1`
- Lead: `0`
- Unreachable: `0`
- Not-built: `0`

## Leads by Confidence
- High: `0`
- Medium: `0`
- Low: `0`

## Notes
- `qubes-core-admin/qvm-tools/qubes-hcl-report` is a dom0-only CLI utility (also invoked with `--yaml-only` by `qubes-core-admin/tests/dispvm_perf.py:493`). No guest, qrexec RPC, `qubesd` admin API, or GUI-daemon caller reaches it.
- Its only direct guest interaction is copying generated HCL files to a user-specified `<AppVM Name>` via `qvm-run -a -q --pass-io --filter-escape-chars -- "$COPY2VM"` (lines 448, 453), which enforces `-t -T` (`libqrexec/replace.c:do_replace_chars`) on guest stdout and stderr and uses `--` option termination and single-quoted alnum-sanitized filenames.
- `r43` vs `r44` delta consists solely of `--no-cache` / `$CACHE_DIR/report.yaml` boot-ID caching added in `r44` v2.6; no security fix is missing in `r43`.
- Ten dom0-local functional/reliability bugs with no untrusted-qube trigger are documented in `CHECKLIST.md` and `FINDINGS.md`.
