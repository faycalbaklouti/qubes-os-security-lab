# Audit Summary — Chunk Q44-G-0127

- **Chunk:** `Q44-G-0127` (`tree=r44`, `class=G`, `qubes-core-admin/qubes/storage/zfs.py:2679-2871`, 193 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)
- **Comparison tree checked:** `r43` (`qubes-core-admin/qubes/storage/zfs.py:2685-2898`)

## Function Verdict Counts
- **Total functions:** 7
- **clean:** 7
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Overview
All seven `ZFSVolume` methods (`is_dirty`, `resize`, `is_outdated`, `latest_clean_snapshot`, `latest_revision`, `revert`, `verify`) were audited line-by-line along with their `ZFSAccessor`, `QubesAdminAPI`, `QubesMiscAPI`, `QubesInternalAPI`, `DispVM`, and qrexec policy callers. No cross-boundary security defects triggerable by an untrusted qube, stub domain, USBVM, NetVM, or peer qube under Qubes OS defaults were found. Five non-security dom0-only functional or defense-in-depth discrepancies (missing `self.rw` guard in `resize`, missing internal `snap in snaps` guard in `revert`, missing `not sninfo.defer_destroy` filter in `latest_clean_snapshot`, wall-clock timestamp comparison and non-ZFS source exception in `is_outdated`, and skipped `self.source` existence check in `verify`) are recorded in `CHECKLIST.md` and `FINDINGS.md`.
