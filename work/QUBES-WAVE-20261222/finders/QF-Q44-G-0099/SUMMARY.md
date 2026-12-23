# Audit Summary: Q44-G-0099

- **Chunk**: `Q44-G-0099` (`tree: r44`, `class: G`, `qubes-core-admin/qubes/tarwriter.py:1-209`, 209 lines)
- **Comparison tree (`r43`)**: identical to `r44` (`diff -u` empty)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q44-G-0099 LEDGER.tsv` -> `OK Q44-G-0099 rows=8` (exit code `0`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Verdict Counts (`LEDGER.tsv`)
- **Total functions**: `8`
- **clean**: `2` (`TarSparseInfo.realsize`, `finalize`)
- **lead**: `6` (`TarSparseInfo.__init__`, `TarSparseInfo.format_sparse_map`, `TarSparseInfo.tobuf`, `get_sparse_map`, `copy_sparse_data`, `main` — all part of consolidated finding `LEAD Q44-G-0099-01`)
- **unreachable**: `0`
- **not-built**: `0`

## Leads Grouped by Confidence (`FINDINGS.md`)
- **Total distinct leads**: `1`
- **High confidence (`1`)**:
  - `LEAD Q44-G-0099-01` (`qubes-core-admin/qubes/tarwriter.py:179`): Compromised qube can trigger dom0 OOM and backup DoS via alternating 512-byte non-zero/zero blocks in `qubes.tarwriter` (default `lvm_thin` and `zfs` pools; ~206 B/entry traced peak -> >2.0 GiB for a default 10 GiB StandaloneVM/TemplateVM `root` volume and >4.0 GiB for a 20 GiB volume against dom0's default 4 GiB RAM ceiling; affects both `r44` and `r43`; new finding).
- **Medium confidence (`0`)**: none
- **Low confidence (`0`)**: none

## Non-Security Edge Cases Noted (`CHECKLIST.md`)
- `TarSparseInfo.realsize` returns `self.size` (`512`) instead of `0` if a direct API caller passes `sparsemap=[]` (unreachable from `main()`).
- `TarSparseInfo.__init__` emits a leading `/` in `self.name` (`/GNUSparseFile.<pid>/<name>`) when `--override-name` has no directory separator (not triggered by `backup.py`, and GNU tar reads `GNU.sparse.name`).
- `get_sparse_map` does not clear `buf` between `readinto()` calls, and `finalize` does not pad member data to 512-byte alignment for non-512-aligned regular files (GNU `tar` warns `A lone zero block`; unreachable for 512-byte-aligned Qubes block volumes).
