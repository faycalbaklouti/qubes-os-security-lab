# Audit Summary: Q43-D-0067

- **Chunk:** `Q43-D-0067` (`r43`, class `R43D`)
- **Target:** `qubes-core-admin/qubes/storage/file.py:1-739`
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0067 LEDGER.tsv` -> `OK Q43-D-0067 rows=53`

## Function Verdict Counts
- **Total functions:** 53
- **clean:** 51
- **lead:** 0
- **unreachable:** 2 (`FilePool.check_block_dev_exists`, `FilePool.target_dir`)
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

No cross-boundary security defects triggerable under Qubes OS defaults were found in `qubes-core-admin/qubes/storage/file.py`. Minor dom0-local reliability gaps (error-path `_export_lock` retention in `FileVolume.start`, `FileVolume.is_outdated()` returning `False` on legacy `FilePool`, `FileVolume.resize()` calling `_resize_snapshot_dev()` when `snapshots_disabled=True`, and uncleaned 0-byte `path_import` on `truncate` failure in `create_sparse_file`) are documented in `CHECKLIST.md`.
