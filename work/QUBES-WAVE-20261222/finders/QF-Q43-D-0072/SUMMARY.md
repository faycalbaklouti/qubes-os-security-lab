# Audit Summary: Q43-D-0072

- **Chunk**: `Q43-D-0072` (`tree=r43`, `class=R43D`, `qubes-core-admin/qubes/storage/zfs.py:892-1791`, 900 lines)
- **Model run**: `ai-gateway` / `gemini/gemini-4-neon` (reasoning level: `xhigh`)
- **Ledger gate**: `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0072 LEDGER.tsv` -> `OK Q43-D-0072 rows=36` (exit `0`)

## Function Counts (`LEDGER.tsv`)
- **Total functions**: 36
- **clean**: 29
- **lead**: 4 (`ZFSAccessor.remove_volume_retried_async._remove_with_promote_async`, `ZFSAccessor.get_volume_snapshots`, `ZFSAccessor.snapshot_volume_async`, `ZFSAccessor.rollback_to_snapshot_async`)
- **unreachable**: 3 (`ZFSAccessor.rename_snapshot_async`, `ZFSAccessor.get_volume_size_async`, `ZFSAccessor.get_volume_creation_async`)
- **not-built**: 0

## Leads Grouped by Confidence (`FINDINGS.md`, 2 distinct leads)

### High confidence (0)
- None.

### Medium confidence (2)
1. **LEAD Q43-D-0072-01** (`qubes-core-admin/qubes/storage/zfs.py:1266`): `ZFSAccessor.remove_volume_retried_async._remove_with_promote_async` runs `zfs promote <clone>` without first deleting uncloned historical `@qubes:*` revisions of the volume being removed/cleared/replaced. ZFS transfers those pre-clone snapshots onto the promoted clone VM, defeating `qvm-remove`/`admin.vm.volume.Clear` erasure and exposing the source VM's deleted revisions via `admin.vm.volume.ListSnapshots` and `admin.vm.volume.Revert` on the clone VM. Present identically in `r44`.
2. **LEAD Q43-D-0072-02** (`qubes-core-admin/qubes/storage/zfs.py:1664`, `1685`, `1551`): `ZFSAccessor.snapshot_volume_async` and `ZFSAccessor.rollback_to_snapshot_async` invalidate `ZFSPropertyCache` only before `await zfs_async(...)` and never re-invalidate after completion, while `ZFSAccessor.get_volume_snapshots` (and the other 5 sync getters) bypass `self._cache.locked()` via `contextlib.nullcontext()`. A concurrent DispVM launch from an untrusted guest (`qubes.StartApp * @anyvm @dispvm allow`) or Admin API info/list query interleaves during `await zfs_async(...)` and permanently pins stale pre-snapshot or pre-rollback state in `qubesd`'s cache (causing persistent DispVM launch DoS under `snapshots_disabled`, or hidden/unpruned revisions and stale post-revert `volsize`/`dirty`/`creation` metadata under defaults). Present identically in `r44`.

### Low confidence (0)
- None.

## Notable Non-Security / Dom0-Only Defects Recorded in `CHECKLIST.md`
- Missing `-t filesystem,volume` in `volume_exists_async:1042`, `volume_exists:1106`, and `get_volume_usage:1722` raises an uncaught `AssertionError` in `Volume.make()` if dom0 sets `zpool set listsnapshots=on`.
- `_remove_with_promote_async:1238` omits `-r` when listing snapshots on parent `.exported/<vid>` datasets and does not assert `dataset_in_root(clone, self.root)` before `zfs promote`.
- `get_volume_usage:1713-1737` uses wall-clock `time.time()` instead of `time.monotonic()` and returns `None` instead of `int` if `volume` is absent from `usage_by_dataset`.
- `remove_volume_retried_async:1289-1299` and `clone`/`rename`/`create` hold the pool-wide `self._cache.locked()` across bounded retry/device-wait sleeps (5s / 10s).
