# Audit Summary — Chunk Q43-D-0069

- **Chunk:** `Q43-D-0069` | tree `r43` | class `R43D` | `qubes-core-admin/qubes/storage/lvm.py:895-1027` (133 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (`xhigh`)
- **Ledger gate:** `python3 /srv/lanes/qubeswave/ledger_check.py Q43-D-0069 LEDGER.tsv` -> `OK Q43-D-0069 rows=7` (exit `0`)

## Function Counts
- **Total functions:** 7
- **clean:** 4 (`_get_lvm_cmdline`, `_process_lvm_output`, `reset_cache`, `refresh_cache`)
- **lead:** 2 (`qubes_lvm_coro`, `reset_cache_coro`)
- **unreachable:** 1 (`pool_exists` — dead helper in `r43` with zero callers, removed in `r44`)
- **not-built:** 0

## Leads Grouped by Confidence

### High
- None

### Medium
1. **LEAD Q43-D-0069-01** (`qubes-core-admin/qubes/storage/lvm.py:992`, `qubes_lvm_coro`): Unbounded `blkdiscard -p 1G` loop on untrusted thin-volume virtual size (`admin.vm.volume.ImportWithSize` under default `85-admin-backup-restore.policy`, or delegated `admin.vm.volume.Resize`) causes persistent dom0 storage/qubesd DoS (also present in `r44`).
2. **LEAD Q43-D-0069-02** (`qubes-core-admin/qubes/storage/lvm.py:1019`, `reset_cache_coro`): Unserialized concurrent `reset_cache_coro()` calls allow an older `lvm lvs` snapshot to finish last and overwrite global `size_cache`, causing `ThinVolume._commit`/`is_dirty`/`stop`/`start` to miss active `-snap` LVs and silently drop or remove a victim qube's persisted session data (also present in `r44`).

### Low
- None

## Non-Security / Reliability Observations
- `_process_lvm_output` (`lvm.py:979`): `assert err` raises `AssertionError` instead of `StoragePoolException` if `lvm` exits non-zero with empty stderr (or only the filtered thin-pool over-provisioning warning), bypassing `except StoragePoolException` handlers in callers.
- `qubes_lvm_coro` (`lvm.py:987`): `environ = {"LC_ALL": "C.UTF-8", **os.environ}` lets an existing `LC_ALL` in `os.environ` override `"C.UTF-8"` (benign under `qubesd.service`, which sets `Environment=LC_ALL=C.UTF-8`).
- `qubes_lvm_coro` (`lvm.py:989-1001`): runs `os.path.exists("/dev/" + cmd[1])` and `blkdiscard` before `_get_lvm_cmdline`'s path assertions, and silently skips `lvremove` if an LV is inactive (no `/dev/<vg>/<lv>` node).
