# Audit Summary: Q44-G-0119

- **Chunk**: `Q44-G-0119` (`r44`, class `G`, `qubes-core-admin/qubes/storage/file.py:1-682`)
- **Model run**: `ai-gateway/gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Date**: 2026-12-23

## Function Verdict Counts
- **Total functions**: 50
- **clean**: 50
- **lead**: 0
- **unreachable**: 0
- **not-built**: 0

## Leads Grouped by Confidence
- **high**: 0
- **medium**: 0
- **low**: 0

No cross-boundary security leads were identified in `qubes-core-admin/qubes/storage/file.py:1-682` under Qubes OS defaults. Non-security functional/reliability observations (such as computing `_block_device_path()` before acquiring `_lock` in `FileVolume.start()`, the missing shrink guard in `FileVolume.resize()`, uncleaned `path_import` on `fh.truncate()` failure, uncleaned stale `path_cow` on `import_data_end()`, and compressed-FS sensitivity in `FileVolume.is_dirty()`) are documented in `CHECKLIST.md`.
