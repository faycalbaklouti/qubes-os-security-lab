# Bug-Class Sweep Checklist - Chunk Q44-G-0122

Target: `r44/qubes-core-admin/qubes/storage/lvm.py:887-1010` (6 functions: `_get_lvm_cmdline`, `_process_lvm_output`, `qubes_lvm_coro`, `reset_cache`, `reset_cache_coro`, `refresh_cache`).

## a. C memory & integer safety
- Checked: Pure Python module invoking external C binaries (`lvm`, `blkdiscard`) via `asyncio.create_subprocess_exec` and `subprocess.Popen`. Checked integer bounds and string formatting of numeric arguments passed to LVM (`lvm.py:923` `--virtualsize=` + `cmd[3]` + `B`, `lvm.py:929` `--size=` + `cmd[2]` + `B`) and upstream validation in `qubes/api/__init__.py:352-372` (`validate_number`), `qubes/api/internal.py:229`, and `qubes/api/admin.py:671`.
- Findings: `validate_number(..., allow_negative=False)` rejects negative values, non-ASCII digits, leading zeros, and values >= 20 decimal digits, preventing integer sign/option injection (`+`/`-` relative sizes in `lvresize`). However, it allows arbitrary unsigned integers up to 19 decimal digits (`9,999,999,999,999,999,999` bytes, ~8.67 EiB) with no upper bound relative to pool/policy limits, which reaches `lvcreate --thin --virtualsize=` (`lvm.py:923`) and subsequently `blkdiscard -p 1G` (`lvm.py:975`) -> see LEAD Q44-G-0122-01.

## b. Shared memory & double-fetch (TOCTOU & async state races)
- Checked: Module-global `size_cache` and `size_cache_time` mutations in `reset_cache` (`lvm.py:997-999`), `reset_cache_coro` (`lvm.py:1002-1004`), and `refresh_cache` (`lvm.py:1007-1010`), plus all readers of `size_cache` across `lvm.py` (`150, 154, 177, 197, 207, 220, 223, 377, 392, 413-414, 467, 496, 504, 548, 696, 706, 712, 716, 736, 849, 884`) and per-volume lock scope (`qubes/storage/__init__.py:164, 278-286`). Also checked `os.path.exists("/dev/" + cmd[1])` before `blkdiscard`/`lvremove` (`lvm.py:972-986`).
- Findings:
  - **LEAD Q44-G-0122-02** (`lvm.py:1002-1004`): `reset_cache_coro()` awaits `init_cache_coro()` with no `asyncio.Lock`, no monotonic sequence counter, and no coordination with synchronous `reset_cache()`. Because `Volume._lock` is per-volume while `size_cache` and `size_cache_time` are module-global, an older in-flight `lvs` subprocess (e.g. triggered by an untrusted AppVM's `@dispvm` lifecycle or `@tag:backup-restore-mgmt`) finishing after a newer victim-qube LVM mutation and cache refresh overwrites `size_cache` with a stale snapshot and stamps `size_cache_time` with the current monotonic time. Downstream effects include silent non-commit in `ThinVolume._commit()` (`lvm.py:496-498`), subsequent permanent snapshot deletion in `ThinVolume._snapshot()` (`lvm.py:774-775`), failed `verify()` (`lvm.py:849`), and leaked `_vid_snap` in `remove()` (`lvm.py:548`).
  - Minor TOCTOU (`lvm.py:972-984`): `/dev/<vid>` could disappear between `os.path.exists()` and `blkdiscard`/`lvremove`; `blkdiscard` errors are ignored and `lvremove` returns an error handled as `StoragePoolException` (no cross-boundary security break).

## c. Path, filename & filesystem safety
- Checked: Path construction `"/dev/" + cmd[1]` (`lvm.py:972, 975`), path assertions in `_get_lvm_cmdline` (`lvm.py:900-901`), and all 23 callers of `qubes_lvm_coro` plus upstream VM/volume/pool/revision validation (`qubes/vm/__init__.py:44-91`, `qubes/api/admin.py:558-571, 984-1055`, `qubes/storage/lvm.py:136-138, 150-156`).
- Findings:
  - No path traversal or arbitrary device deletion under Qubes OS defaults: VM names are strictly restricted to `^[a-zA-Z][a-zA-Z0-9_.-]*$` (<=31 chars, no `/`), volume names are fixed (`root`, `private`, `volatile`, `kernel`, `private-changes`), revisions are matched against `volume.revisions` (`<digits>-back`) in `admin.py:570`, and `volume_group`/`thin_pool` are verified against existing thin pools in `lvs` (`ThinPool.setup`, `lvm.py:150-156`).
  - Ordering/robustness notes (non-security): `qubes_lvm_coro` (`lvm.py:971-984`) runs `os.path.exists("/dev/" + cmd[1])` and `blkdiscard` before `_get_lvm_cmdline(cmd)` validates `len(cmd) == 2`, `not cmd[1].startswith("/")`, and `"/" in cmd[1]`. Additionally, `if not os.path.exists("/dev/" + cmd[1]): return None` (`lvm.py:972-974`) silently skips `lvremove` for an existing but inactive LV that has no `/dev/<vg>/<lv>` node (functional leak if an LV is deactivated).

## d. Protocol framing & escaping
- Checked: `_process_lvm_output` (`lvm.py:946-965`), exception propagation through `QubesDaemonProtocol.send_exception` (`qubes/api/__init__.py:570-577`), logging calls (`lvm.py:958, 960, 985`), and `qubes-rpc/admin.vm.volume.Import:43-105`.
- Findings:
  - `log.debug(stdout)` (`lvm.py:958`) and `log.warning(err)` (`lvm.py:960`) pass a single argument without format args, so `%` characters in LVM output are not format-expanded. `log.debug("Invoked with arguments %r", cmd)` (`lvm.py:985`) uses `%r`.
  - `err = err.replace("%", "%%")` (`lvm.py:963`) escapes `%` before raising `StoragePoolException(err)`. `QubesDaemonProtocol.send_exception` transmits `str(exc)` to the API caller; for `@tag:backup-restore-mgmt`, pool/VG/LV identifiers are already exposed by `admin.vm.volume.Info`.
  - `stderr.decode()` (`lvm.py:954`) uses strict UTF-8; LVM diagnostics in dom0 are ASCII/UTF-8 unless LVM scans untrusted guest devices (mitigated on LVM installs by `devices/use_devicesfile` / `global_filter`; see QSB-078 and `#11413`).

## e. Command & option injection (Shell/C/Python)
- Checked: `_get_lvm_cmdline` (`lvm.py:889-943`), `qubes_lvm_coro` (`lvm.py:968-994`), and subprocess environment construction (`lvm.py:970`).
- Findings:
  - All subprocess invocations use `asyncio.create_subprocess_exec(*cmd, ...)` (no shell interpretation).
  - Every LVM subcommand in `_get_lvm_cmdline` uses `--` before positional LV/VG arguments (`lvm.py:902, 912, 924, 929, 932, 935`), and `--name=` / `--virtualsize=` / `--size=` use `=` syntax with validated identifiers/digits.
  - `blkdiscard` (`lvm.py:975`) omits `--`, but its target argument is always prefixed with `"/dev/"`, preventing option parsing.
  - Non-security bugs noted:
    1. `environ = {"LC_ALL": "C.UTF-8", **os.environ}` (`lvm.py:970`, also lines 300 and 320 outside chunk) has reversed dict-merge precedence: any pre-existing `LC_ALL` in `os.environ` overwrites `"C.UTF-8"`. Mitigated in dom0 because `qubesd.service` sets `Environment=LC_ALL=C.UTF-8` and guests cannot control dom0's `qubesd` environment.
    2. In `r44`, `_get_lvm_cmdline` (`lvm.py:927-929`) changed `extend`/`lvextend` to `resize`/`lvresize --size=<size>B -- <lv>` without `--force`/`--yes`, and `qubes_lvm_coro` (`lvm.py:986-992`) does not pass `stdin=subprocess.DEVNULL`. Under `qubesd.service` (`StandardInput=null`), shrink prompts fail on EOF; if called interactively, `lvresize` waits for confirmation. Not reachable by untrusted qubes under default policy (`admin.vm.volume.Resize` is in empty `admin-local-rwx`; `dispvm.py:540` only expands).
    3. `blkdiscard` (`lvm.py:975`) does not prepend `_sudo` when `os.getuid() != 0`, unlike `_get_lvm_cmdline` (`lvm.py:938-941`); `qubesd` runs as root so this only affects non-root test/CLI callers.

## f. Policy, authorization & state machine
- Checked: All `.policy` files in `r44` (`85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `90-default.policy`, `91-admin-default-deny.policy`, `admin-{local,global}-{ro,rwx}`), `qubes/ext/admin.py`, `qubes/ext/backup_restore.py`, and `qubes/api/admin.py` / `qubes/api/internal.py`.
- Findings:
  - Under default policies, two untrusted caller classes reach this chunk:
    1. `@anyvm` via `90-default.policy` (`qubes.VMShell`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.GetImageRGBA` with `@anyvm @dispvm allow`), invoking `admin.vm.CreateDisposable`/`admin.vm.Start` and auto-cleanup stop/remove -> `qubes_lvm_coro` and `reset_cache_coro`.
    2. `@tag:backup-restore-mgmt` (untrusted paranoid-mode backup restore DispVM) via `85-admin-backup-restore.policy:5-10, 22-26`, invoking `admin.vm.Create.*`, `admin.vm.CreateInPool.*`, `admin.vm.volume.Import`, `admin.vm.volume.ImportWithSize`, and `admin.vm.volume.Info` on `@tag:backup-restore-in-progress` VMs -> `qubes_lvm_coro`, `reset_cache_coro`, `refresh_cache`, and `reset_cache`.
  - State machine break: LEAD Q44-G-0122-02 (`reset_cache_coro` stale overwrite corrupts `size_cache`-backed state predicates `is_dirty()`, `_vid_current`, `_commit()`, `verify()`, and `remove()`).

## g. Network & firewall
- Checked: Entire chunk (`lvm.py:887-1010`) and callers.
- Findings: Clean / not applicable; `qubes/storage/lvm.py` performs dom0 local LVM thin-pool management only and contains no networking, routing, DNS, or firewall logic.

## h. Error paths & resource exhaustion
- Checked: Error handling and resource usage in `_get_lvm_cmdline` (`lvm.py:889-943`), `_process_lvm_output` (`lvm.py:946-965`), `qubes_lvm_coro` (`lvm.py:968-994`), `reset_cache` (`lvm.py:997-999`), `reset_cache_coro` (`lvm.py:1002-1004`), and `refresh_cache` (`lvm.py:1007-1010`).
- Findings:
  - **LEAD Q44-G-0122-01** (`lvm.py:975-983`): Unbounded `blkdiscard -p 1G /dev/<vid>` on volume removal. An untrusted `@tag:backup-restore-mgmt` DispVM can pass a multi-PiB `requested_size` to `admin.vm.volume.ImportWithSize` (creating a 0%-allocated sparse thin LV), immediately close stdin to fail `dd`, and trigger non-cancellable `internal.vm.volume.ImportEnd` -> `ThinVolume.import_data_end(False)` -> `qubes_lvm_coro(["remove", ...])`. `blkdiscard -p 1G` iterates over the full virtual size in 1 GiB steps (up to ~16.7 million `BLKDISCARD` ioctls per `16 PiB - 4 MiB` LV), holding `ThinVolume._lock` and hammering dom0 CPU and the shared `qubes_dom0/vm-pool` `dm-thin` metadata lock, amplifiable across many VMs created via `admin.vm.Create.AppVM` and persisting even after the restore DispVM is killed.
  - Non-security error-path notes:
    1. `_process_lvm_output` (`lvm.py:962`) uses `assert err, ...` on non-zero return codes; if `lvm` is killed silently or prints only the filtered `"exceeds the size of thin pool"` warning, it raises `AssertionError` instead of `StoragePoolException`, bypassing `except qubes.exc.StoragePoolException` in `_reset`, `_remove_revisions`, and `_discard_import` (caught at top level by `QubesDaemonProtocol.respond`, so `qubesd` stays up).
    2. `refresh_cache()` -> `reset_cache()` (`lvm.py:997-999, 1007-1010`) invokes synchronous `subprocess.Popen.communicate()` on `qubesd`'s asyncio event loop thread. Rate-limited to once per 30s unless `init_cache()` fails before updating `size_cache_time`; if `lvs` stalls under LVM/dm-thin lock contention, `refresh_cache()` freezes the entire `qubesd` event loop until `lvs` returns.

## i. Historical QSB & duplicate check
- Checked: `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`, `patches/`) for `lvm.py`, `blkdiscard`, `size_cache`, `reset_cache_coro`, `lvresize`, `ImportWithSize`, and paranoid backup restore.
- Findings:
  - Related prior items: QSB-050 (TemplateVM reinstall private volume), QSB-078 (LVM `global_filter` / XSA-396), `QubesOS/qubes-issues#11413` (btrfs missing LVM devicesfile), `ADV:42` (`qubes-core-admin-s5b-main.patch`: `ThinVolume.revert()` revision validation outside this chunk), `ADV:02`/`#11358`/`#11412`/`#11414`/`ADV:67`/`ADV:87` (paranoid backup restore tag/name/property issues), and `docs/uncovered-territories-coverage-2026-12-12.md` entry U1b (`admin.vm.volume.ImportWithSize` checked exact byte count enforcement only).
  - Neither LEAD Q44-G-0122-01 (`blkdiscard -p 1G` unbounded virtualsize discard DoS) nor LEAD Q44-G-0122-02 (`reset_cache_coro` unserialized `size_cache` stale-overwrite race) appears in `history.tsv` or `ref/tracker/`. Both are new.
