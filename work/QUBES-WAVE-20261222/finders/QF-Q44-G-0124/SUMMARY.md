# Audit Summary: Q44-G-0124

- **Chunk:** `Q44-G-0124` (`r44`, class `G`, `qubes-core-admin/qubes/storage/zfs.py:1-891`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning level `xhigh`)
- **r43 comparison:** Lines 1-891 of `qubes-core-admin/qubes/storage/zfs.py` are identical between `r43` and `r44`.

## Function Verdict Counts
- **Total functions:** 43
- **clean:** 41
- **lead:** 1 (`ZFSPool.__init_container`, `zfs.py:613-653`)
- **unreachable:** 1 (`ZFSPool.destroy`, `zfs.py:660-731` — uncalled in `r44` runtime because `qubes/app.py:remove_pool` never calls `pool.destroy()`; contains a latent root-pool `zfs inherit` isolation-stripping hazard noted in `exp-u49` Finding 04)
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 1
  - `LEAD Q44-G-0124-01` (`qubes-core-admin/qubes/storage/zfs.py:613`): `ZFSPool.__init_container` skips `volmode=dev` enforcement when adopting an already-flagged ZFS dataset and never sets `snapdev=hidden` or `mountpoint=none` on adopted containers (opt-in ZFS + non-default admin dataset prep; duplicate of `AUDIT:exp-u49-2026-12-14` Finding 04, unfixed in `r43` and `r44`).

## Non-Security Reliability Notes (Recorded in `CHECKLIST.md`)
- `_generate_zfs_command` (`zfs.py:336`): `{"LC_ALL": "C.UTF-8", **os.environ}` lets `os.environ["LC_ALL"]` override `"C.UTF-8"` (dom0-only; `qubesd.service` sets `Environment=LC_ALL=C.UTF-8`).
- `ZFSPool.init_volume` (`zfs.py:608`): passes `cfg.get("snap_on_start_forensics", False)`, ignoring pool-level `self.snap_on_start_forensics` (duplicate of `exp-u49` Finding 04).
- `ZFSPropertyCache` (`zfs.py:805-891`): docstring assumes sync callers need no lock in single-threaded `qubesd`, which is false across `await` boundaries when async mutators invalidate before `await zfs_async(...)`; also `dataset_in_root` (`zfs.py:118-129`) does not match `obj@snap` inside `invalidate_recursively` (`zfs.py:886`) (latent because `ZFSAccessor` currently only caches `Volume` keys).
