# Bug-Class Security Sweep — Chunk Q43-D-0069

Chunk: `Q43-D-0069` | tree `r43` | `qubes-core-admin/qubes/storage/lvm.py:895-1027` (133 lines, 7 functions: `pool_exists`, `_get_lvm_cmdline`, `_process_lvm_output`, `qubes_lvm_coro`, `reset_cache`, `reset_cache_coro`, `refresh_cache`).

---

## (a) C Memory & Integer Safety
- **Checked:** Not C code (pure Python module in `qubes-core-admin`). Checked integer/string conversions and numeric size bounds passed to native LVM/util-linux tools:
  - `_get_lvm_cmdline` (`lvm.py:940,946`): builds `"--virtualsize=" + cmd[3] + "B"` and `"--size=" + cmd[2] + "B"`. Upstream `AbstractQubesAPI.validate_size()` (`qubes/api/__init__.py:249-263`) restricts numeric sizes from `admin.vm.volume.Resize` (`admin.py:514`) and `internal.vm.volume.ImportBegin` (`internal.py:222`) to ASCII digits with `< 20` digits (up to `9999999999999999999` bytes, ~10 EB) and no leading zeros.
  - `qubes_lvm_coro` (`lvm.py:992`): passes `"/dev/" + cmd[1]` to `blkdiscard -p 1G` whose internal 64-bit byte-offset loop iterates from `0` to the device's virtual byte size in `1 GiB` steps. No upper bound on thin-volume virtual size is enforced in `validate_size()`, `ThinVolume.import_data()`, `_get_lvm_cmdline()`, or `qubes_lvm_coro()` (see **LEAD Q43-D-0069-01** under `(h)`).
  - `refresh_cache` (`lvm.py:1026`): compares `size_cache_time + 30 < time.monotonic()` (Python floats, monotonic clock — immune to wall-clock rollback or integer overflow).
- **Result:** Clean for memory safety; unbounded thin-volume virtual size tracked under `(h)` as **LEAD Q43-D-0069-01**.

## (b) Shared Memory & Double-Fetch / TOCTOU
- **Checked:** No Xen grant rings or X11 SHM. Checked filesystem TOCTOU and concurrent async cache/subprocess races:
  - `qubes_lvm_coro` (`lvm.py:989-1001`): checks `os.path.exists("/dev/" + cmd[1])` before spawning `blkdiscard` and then `lvremove --force`. If an LV exists in LVM metadata but is inactive (no `/dev/<vg>/<lv>` symlink), line 989 returns `None` without running `lvremove` (minor dom0-local reliability quirk; guests cannot deactivate dom0 LVs).
  - `reset_cache_coro` (`lvm.py:1019-1021`): awaits `init_cache_coro()` (spawning a read-only `lvm lvs --reportformat=json` subprocess) and unconditionally overwrites the module-global `qubes.storage.lvm.size_cache` and `size_cache_time` with **no lock, no generation counter, and no monotonicity guard**. Concurrent LVM operations across different volumes (e.g., any untrusted guest rapidly spawning/stopping `@dispvm`s via default `90-default.policy` while a victim qube starts, stops/commits, or imports a volume) can spawn two `lvm lvs` subprocesses whose completions interleave out of order: an older snapshot captured before a victim's LV creation/rename finishes last and overwrites `size_cache`, causing `ThinVolume._commit()` (`lvm.py:496`), `is_dirty()` (`lvm.py:706`), `abort_if_import_in_progress()` (`lvm.py:696`), and `remove()` (`lvm.py:548`) to operate on stale state and silently skip committing or delete a victim qube's `-snap` volume on next start (**LEAD Q43-D-0069-02**).
- **Result:** One lead (**LEAD Q43-D-0069-02** at `lvm.py:1019-1021`).

## (c) Path, Filename & Filesystem Safety
- **Checked:**
  - `qubes_lvm_coro` (`lvm.py:989,992`): constructs `"/dev/" + cmd[1]` before `_get_lvm_cmdline` runs its path assertions (`lvm.py:917-918`: `assert not cmd[1].startswith("/")` and `assert "/" in cmd[1]`).
  - Traced every caller of `qubes_lvm_coro` (`lvm.py:426-808`) and every path into `vid`:
    - `ThinPool.init_volume` (`lvm.py:137`): `"{volume_group}/vm-{vm_name}-{vol_name}"`.
    - `volume_group` and `thin_pool` are verified by `ThinPool.setup()` (`lvm.py:149-157`) against live `size_cache` keys from `lvm lvs` (`vg_name/lv_name`), and `admin.pool.Add` is `scope="global", write=True` (default deny for all qubes).
    - `vm_name` is enforced by `qubes.vm.validate_name()` (`qubes/vm/__init__.py:44-96`) to match `\A[a-zA-Z][a-zA-Z0-9_.-]*\Z` with length `<= 31` (no `/`, no NUL, no leading `-`, so `..` cannot form a parent-directory component inside `vm-<name>-<vol>`).
    - `vol_name` is fixed (`root`, `private`, `volatile`, `kernel`) in VM classes and allowlisted in `admin.py:1282`.
    - Revision IDs (`_remove_revisions`, `revert`) come from `size_cache` keys matching `self.vid + "-<int>-back"` (`lvm.py:389-405`) and `admin.vm.volume.Revert` enforces membership in `volume.revisions` (`admin.py:451`).
  - Running `blkdiscard` before `_get_lvm_cmdline`'s assertions is a minor defense-in-depth ordering issue, not reachable with malicious paths from any guest.
- **Result:** Clean for cross-boundary path traversal / symlink attacks.

## (d) Protocol Framing & Escaping
- **Checked:**
  - `_process_lvm_output` (`lvm.py:963-982`): decodes `stderr` with `.decode()` (UTF-8 strict), strips lines containing `"exceeds the size of thin pool"`, logs `stdout` (`bytes`) via `log.debug(stdout)` (no `%`-formatting occurs because `args` is empty in `logging.LogRecord.getMessage()`), logs `err` via `log.warning(err)`, and escapes `%` -> `%%` (`lvm.py:980`) before raising `StoragePoolException(err)`.
  - `qubes_lvm_coro` (`lvm.py:987`): constructs `environ = {"LC_ALL": "C.UTF-8", **os.environ}`. Because `**os.environ` appears second, an existing `LC_ALL` in `os.environ` overrides `"C.UTF-8"` (dom0-local bug only: `qubesd.service` sets `Environment=LC_ALL=C.UTF-8` and no guest controls `qubesd`'s environment).
  - Under default LVM isolation (devices file / `global_filter`), guests cannot inject arbitrary bytes into dom0 LVM stderr.
- **Result:** Clean for cross-boundary framing/escaping defects.

## (e) Command & Option Injection (Shell / C / Python)
- **Checked:**
  - `_get_lvm_cmdline` (`lvm.py:906-960`): every LVM action (`remove`, `clone`, `create`, `extend`, `activate`, `rename`) builds a Python `list` passed to `asyncio.create_subprocess_exec(*cmd, ...)` (`lvm.py:1003`, no shell). Every option uses `--option=value` binding (`--name=`, `--virtualsize=`, `--size=`) and every positional argument follows a `"--"` option terminator (`lvm.py:919,929,941,946,949,952`).
  - `qubes_lvm_coro` (`lvm.py:992-999`): `pre_cmd = ["blkdiscard", "-p", "1G", "/dev/" + cmd[1]]` uses `create_subprocess_exec` with no shell; the device argument always starts with `"/dev/"` (cannot be parsed as a `-` flag).
  - `reset_cache` (`lvm.py:1015`) and `reset_cache_coro` (`lvm.py:1020`): invoke fixed argv `_init_cache_cmd` (`lvm.py:238-252`) with `Popen`/`create_subprocess_exec` (no shell, no caller arguments).
  - `_sudo` (`"sudo"`) and `_lvm` (`"lvm"`) (`lvm.py:36,955-958`) rely on `PATH`, which is trusted in dom0 (`qubesd` runs as `uid == 0` under systemd).
  - Unsupported `action` raises `NotImplementedError` (`lvm.py:954`).
- **Result:** Clean.

## (f) Policy, Authorization & State Machine
- **Checked:**
  - Traced all default Qubes OS 4.3 qrexec policies (`qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `90-default.policy`) to determine which untrusted qubes can reach the chunk:
    1. **Any AppVM (default policy):** `90-default.policy` allows `@anyvm -> @dispvm` for `qubes.GetImageRGBA`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.VMShell`, `qubes.VMExec`, `qubes.VMExecGUI`. Each invocation calls `admin.vm.CreateDisposable` + `admin.vm.Start` -> `ThinVolume.start()` / `stop()` / `remove()` -> `qubes_lvm_coro` and `reset_cache_coro`. This is the trigger surface for **LEAD Q43-D-0069-02**.
    2. **Paranoid backup-restore DispVM (`@tag:backup-restore-mgmt`, default policy):** `85-admin-backup-restore.policy:5-7,19-21` allows `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}`, `admin.vm.volume.Import`, `admin.vm.volume.ImportWithSize`, and `admin.vm.volume.Info` on `@tag:backup-restore-in-progress` VMs. `ImportWithSize` reaches `qubes_lvm_coro(["create", ..., str(size)])` and on short read/EOF reaches `qubes_lvm_coro(["remove", self._vid_import])` -> `blkdiscard -p 1G`. This is the trigger surface for **LEAD Q43-D-0069-01**.
    3. **Other `admin.pool.*` / `admin.vm.volume.*` methods (`admin.pool.Add`, `Resize`, `Revert`, `CloneFrom`/`CloneTo`):** default-deny (`include/admin-global-rwx`, `include/admin-local-rwx` are empty by default); only reachable if an administrator grants delegated management rights (which also reaches `ImportWithSize`/`Resize` -> **LEAD Q43-D-0069-01**).
  - `pool_exists` (`lvm.py:897-903`): dead code in `r43`, zero callers in any repo or test, removed in `r44`.
- **Result:** State-machine cache corruption in `reset_cache_coro` (**LEAD Q43-D-0069-02**) and policy-reachable DoS in `qubes_lvm_coro` (**LEAD Q43-D-0069-01**).

## (g) Network & Firewall
- **Checked:** Not applicable — `qubes/storage/lvm.py` performs dom0 local LVM block storage management only and touches no network interfaces, nftables/iptables rules, routing, conntrack, or DNS.
- **Result:** Clean (N/A).

## (h) Error Paths & Resource Exhaustion
- **Checked:**
  - **Unbounded `blkdiscard -p 1G` loop in `qubes_lvm_coro` (`lvm.py:988-1000`):** On `cmd[0] == "remove"`, `qubes_lvm_coro` unconditionally executes `blkdiscard -p 1G /dev/<cmd[1]>` and `await p.communicate()` with **no timeout**, **no cap on virtual size**, and **no check of whether the thin LV has any allocated blocks**. A compromised paranoid backup-restore DispVM (`@tag:backup-restore-mgmt`) can create zero-allocation multi-TiB/PiB thin LVs via `admin.vm.volume.ImportWithSize` (`validate_size()` permits up to 19 decimal digits; LVM2 thin LVs allow up to `16 PiB - 4 MiB` with default 4 MiB extents, creating them in milliseconds with 0 physical space used) and immediately close stdin, triggering `ImportEnd(success=False)` -> `qubes_lvm_coro(["remove", ...])` -> `blkdiscard -p 1G` issuing up to ~16.7 million sequential `BLKDISCARD` ioctls per volume while holding `ThinVolume._lock`, running uncancelled in dom0 (`self.cancellable = False`) even after client disconnect, and hammering the single-threaded dm-thin pool workqueue across multiple concurrently created VMs (**LEAD Q43-D-0069-01**).
  - `_process_lvm_output` (`lvm.py:979`): `assert err, "Command exited unsuccessful, but printed nothing to stderr"` raises `AssertionError` instead of `StoragePoolException` if `lvm` exits non-zero with empty stderr (e.g., killed by `SIGKILL` or printing only the filtered `"exceeds the size of thin pool"` warning). That can skip `except StoragePoolException:` cleanup in `QubesVM.on_domain_stopped` (`qubesvm.py:1656`), `_reset` (`lvm.py:427`), and `_remove_revisions` (`lvm.py:458`). Not directly triggerable by an untrusted guest under normal conditions (reliability defect only, not a security lead).
  - `refresh_cache` (`lvm.py:1024-1027`) + `reset_cache` (`lvm.py:1014-1016`): `refresh_cache()` invokes synchronous `subprocess.Popen` (`init_cache()`) on `qubesd`'s asyncio loop, but is gated by a 30-second monotonic cooldown (`size_cache_time + 30 < time.monotonic()`), bounding CPU/blocking cost to at most one `lvm lvs` call per 30 seconds.
- **Result:** One lead (**LEAD Q43-D-0069-01** at `lvm.py:992-1000`).

## (i) Historical QSB & Duplicate Check
- **Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:**
  - `QSB-050` (`qubes-core-admin`): reinstalling a TemplateVM did not reset its private volume (unrelated to lines 895-1027).
  - `QSB-078` (`qubes-lvm2` `global_filter`), `QubesOS/qubes-issues#11413`, `QubesOS/qubes-core-admin-linux#255`, `QubesOS/qubes-dist-upgrade#26`: LVM scanning of guest-controlled block devices / missing LVM devices file on Btrfs or initramfs (unrelated to `blkdiscard -p 1G` DoS or `reset_cache_coro` async cache overwrite race).
  - `ADV:42-MEDIUM` (`42-MEDIUM-pci-permissive-truthiness-...md`): touched `lvm.py` only for `ThinVolume.revert()` revision validation (`lvm.py:720-742`, outside this chunk).
  - `ADV:02-MEDIUM` / `ADV:67-LOW` / `ADV:87-MEDIUM`: paranoid backup restore tag/feature/name issues (`85-admin-backup-restore.policy`), none involving `lvm.py`, `ImportWithSize` size bounds, `blkdiscard`, or `reset_cache_coro`.
  - No entry in `history.tsv` or `ref/tracker/` covers **LEAD Q43-D-0069-01** or **LEAD Q43-D-0069-02**.
- **Result:** Both leads are new (not previously reported in `history.tsv` or `ref/tracker/`).
