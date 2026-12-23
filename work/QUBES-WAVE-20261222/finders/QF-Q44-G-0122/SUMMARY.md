# Audit Summary - Chunk Q44-G-0122

- **Chunk:** `Q44-G-0122` (`tree r44`, `class G`, `qubes-core-admin/qubes/storage/lvm.py:887-1010`)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Verdict Counts
- Total functions: 6
- `clean`: 4 (`_get_lvm_cmdline`, `_process_lvm_output`, `reset_cache`, `refresh_cache`)
- `lead`: 2 (`qubes_lvm_coro`, `reset_cache_coro`)
- `unreachable`: 0
- `not-built`: 0

## Leads by Confidence

### High (0)
- None

### Medium (2)
- `LEAD Q44-G-0122-01` (`qubes-core-admin/qubes/storage/lvm.py:975`): Unbounded `blkdiscard -p 1G` loop on untrusted multi-PiB thin-volume virtual size from `admin.vm.volume.ImportWithSize` (`@tag:backup-restore-mgmt -> dom0`, default `85-admin-backup-restore.policy`) causes persistent non-cancellable dom0 CPU and shared `dm-thin` metadata-lock DoS. Also present in `r43` (`lvm.py:985-1000`).
- `LEAD Q44-G-0122-02` (`qubes-core-admin/qubes/storage/lvm.py:1002`): Unserialized async `reset_cache_coro()` overwrites module-global `size_cache` and `size_cache_time` with an older in-flight `lvs` snapshot (triggerable by `@anyvm` via `@dispvm` lifecycle under default `90-default.policy`), causing `ThinVolume._commit()` to silently skip committing a victim qube's dirty snapshot and subsequent `ThinVolume.start()` -> `_snapshot()` to permanently delete it, plus failed `verify()` or leaked `-snap` volumes. Also present in `r43` (`lvm.py:1019-1021`).

### Low (0)
- None

## Non-Security Notes
- `lvm.py:970`: `environ = {"LC_ALL": "C.UTF-8", **os.environ}` reverses dict-merge precedence so a pre-existing `LC_ALL` in `os.environ` overrides `"C.UTF-8"` (mitigated in dom0 by `qubesd.service:Environment=LC_ALL=C.UTF-8`).
- `lvm.py:927-929` (`r44` delta vs `r43`): `lvresize --size=<size>B -- <lv>` omits `--force`/`--yes` (and `qubes_lvm_coro` omits `stdin=subprocess.DEVNULL`), causing shrink operations to fail on EOF under `qubesd.service` or prompt interactively (not reachable by untrusted qubes under default policy).
- `lvm.py:972-974`: `if not os.path.exists("/dev/" + cmd[1]): return None` skips `lvremove` for inactive LVs that have no `/dev/<vg>/<lv>` device node, and `blkdiscard` at line 975 runs before `_get_lvm_cmdline()` asserts and without `_sudo` when `os.getuid() != 0`.
- `lvm.py:962`: `assert err` raises `AssertionError` instead of `StoragePoolException` if `lvm` exits non-zero with empty or fully filtered stderr, bypassing `except StoragePoolException` in cleanup callers.
