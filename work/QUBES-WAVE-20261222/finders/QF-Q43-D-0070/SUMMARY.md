# Audit Summary — Q43-D-0070

- **Chunk:** `Q43-D-0070` (`qubes-core-admin/qubes/storage/reflink.py:1-592`, tree `r43`, class `R43D`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts

- **Total functions:** 50
- **clean:** 50
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

- **high:** 0
- **medium:** 0
- **low:** 0

## Notes

All 50 functions in `qubes-core-admin/qubes/storage/reflink.py` were inspected in source order in 200-line blocks and verified across all nine bug classes against the Qubes OS cross-boundary threat model. No cross-boundary security defects were found. Five minor non-security functional/reliability quirks are recorded in `CHECKLIST.md` (`revisions_to_keep == -1` handling in `_add_revision`/`_prune_revisions`/`_import_data_end_unlocked`; missing `is_dirty()`/in-progress import guards in `import_data`; `is_outdated` false-negative on in-place `snapshots_disabled` sources; unflushed `write(b"foo")` in `is_supported`; deferred `int` coercion of `revisions_to_keep` in `ReflinkPool.__init__`).
