# Audit Summary — Chunk Q43-D-0073

- **Chunk:** `Q43-D-0073` (`r43`, class `R43D`)
- **Scope:** `qubes-core-admin/qubes/storage/zfs.py:1792-2684` (893 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts
- **Total functions audited:** 35
- **clean:** 34
- **lead:** 1
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence

### High
- None

### Medium
- `Q43-D-0073-01` | `qubes-core-admin/qubes/storage/zfs.py:2427` (`ZFSVolume.start`) — Skips wiping and re-cloning `snap_on_start` volumes when persistent ZFS property `org.qubes:dirty=on` remains set (after unclean shutdown on a late-imported/encrypted ZFS pool or a `StoragePoolException` swallowed in `QubesVM.on_domain_stopped`), allowing compromised AppVM `root` or named DispVM `root`+`private` state to persist across restart/reboot and bypass template security updates. Confirmed present in `r44` (`zfs.py:2419-2446`) and absent from `lvm.py`, `reflink.py`, and `file.py`.

### Low
- None

## Non-Security / Dom0-Internal Notes Recorded in CHECKLIST.md
- `ZFSVolume.import_data` (`2643-2665`) does not reject `save_on_stop=False` (unlike `file.py`/`reflink.py`/`lvm.py`), but imported data cannot persist past `start()` because `org.qubes:dirty` remains unset.
- `ZFSVolume.import_data_end` (`2667-2684`) omits checking existence of `self.importing_volume_name` before `_remove_volume_if_exists()` and omits rollback on failure, but `internal.vm.volume.ImportEnd` is dom0-only and unreachable out-of-order from untrusted qubes.
- `ZFSVolume.stop` (`2506-2515`) omits `volume_exists_async` before `set_volume_dirty_async(..., False)` when `snap_on_start_forensics=True`.
- `ZFSVolume.remove` (`2321-2327`) leaves empty VM parent datasets behind (already tracked upstream as `#9855`).

## Gate Verification
- `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0073 LEDGER.tsv`: `OK Q43-D-0073 rows=35` (exit 0).
