# Audit Summary — Q43-D-0071

- **Chunk:** `Q43-D-0071` (`tree r43`, `class R43D`, `qubes-core-admin/qubes/storage/zfs.py:1-891`, 891 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`thinking=xhigh`)
- **Comparison tree (`r44`):** `qubes-core-admin/qubes/storage/zfs.py:1-891` is byte-identical between `r43` and `r44`.

## Function Verdict Counts
- **Total functions:** 43
- **clean:** 40
- **lead:** 1
- **unreachable:** 2 (`Volume.snapshot`, `ZFSPool.destroy`)
- **not-built:** 0

## Leads Grouped by Confidence
### High
- None

### Medium
- None

### Low
- `LEAD Q43-D-0071-01` (`qubes-core-admin/qubes/storage/zfs.py:613`, `ZFSPool.__init_container`): Adopting an existing ZFS container dataset with `org.qubes-os:part-of-qvm-pool=true` skips enforcing `volmode=dev`, `mountpoint=none`, and `snapdev=hidden` (and adopting unflagged datasets or creating fresh ones omits `mountpoint=none`/`snapdev=hidden`), allowing guest-controlled ZVOL partitions to be scanned and probed by dom0 udev if `volmode=full` persists on the adopted dataset. Opt-in ZFS + admin-prepared dataset precondition; already documented in internal tracker `exp-u49-2026-12-14` Finding 04 (`bug:low`), unfixed in both `r43` and `r44`.

## Notable Non-Security Functional / Reliability Bugs Logged
- `_generate_zfs_command` (`zfs.py:336`): `{"LC_ALL": "C.UTF-8", **os.environ}` lets an existing dom0 `LC_ALL` overwrite `C.UTF-8`, breaking English stderr parsing in `_process_zfs_output` on non-English dom0 locales.
- `ZFSPool.init_volume` (`zfs.py:608`): ignores pool-level `self.snap_on_start_forensics` (defaults to `False`; previously noted in `exp-u49` Finding 04).
- `ZFSPool.destroy` (`zfs.py:660-731`, unreachable from `Qubes.remove_pool`): strips `volmode` and `org.qubes-os:part-of-qvm-pool` via `zfs inherit` on root-pool containers while leaving child qube ZVOLs intact (previously noted in `exp-u49` Finding 04).
- `ZFSPool.get_volume` (`zfs.py:733-739`): returns an unconfigured `ZFSVolume` instead of raising `KeyError` on unknown `vid` (same pattern as `lvm.py`), making `src_volume in pool.volumes` always `True` in `admin.vm.volume.CloneTo`.
- `ZFSPropertyCache` (`zfs.py:805-891`): sync `ZFSAccessor` callers bypass `self.__lock` while async mutators (`snapshot_volume_async`, `rollback_to_snapshot_async`) invalidate cache before `await zfs_async(...)`, permitting stale cache re-population; `dataset_in_root` (`zfs.py:129`) also would not match `VolumeSnapshot` keys (`obj@snap`) in `invalidate_recursively` (`zfs.py:886`) if snapshot keys were ever cached.
- `ZFSPool.__init__` (`zfs.py:514-550`): lacks validation on `self.container` (defense-in-depth only; `admin.pool.Add` is `admin-global-rwx`, denied by default).
