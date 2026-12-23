# Bug-Class Sweep Checklist: Q43-D-0085

Chunk: `Q43-D-0085` | Tree: `r43` | File: `qubes-core-admin/qubes/vm/qubesvm.py:2978-2997` | Function: `_patch_volume_config` (lines 2980-2997).

Note: Lines 2978-2979 are blank lines separating `_patch_pool_config` from `_patch_volume_config`. All 20 lines of the chunk were inspected in full, along with callers (`QubesVM.create_on_disk` at `qubes/vm/qubesvm.py:2232-2259`, `QubesVM.clone_disk_files` at `qubes/vm/qubesvm.py:2287-2327`, `QubesAdminAPI._vm_create` at `qubes/api/admin.py:1212-1320`), callees (`_clean_volume_config` at `qubes/vm/qubesvm.py:2943-2953`, `_patch_pool_config` at `qubes/vm/qubesvm.py:2956-2977`), and downstream consumers (`qubes.storage.Storage.__init__`/`init_volume` at `qubes/storage/__init__.py:560-615`).

## a. C memory & integer safety
- **Checked:** `qubes-core-admin/qubes/vm/qubesvm.py:2978-2997`.
- **Result:** Clean / not applicable. Pure Python dictionary comprehension and loop over `volume_config.items()`; no C code, FFI, `ctypes`, buffer indexing, or integer arithmetic.

## b. Shared memory & double-fetch
- **Checked:** `qubes-core-admin/qubes/vm/qubesvm.py:2980-2997` and caller `QubesVM.create_on_disk` (`qubes/vm/qubesvm.py:2232-2259`).
- **Result:** Clean. Operates solely on in-process Python dictionaries (`volume_config`, `pool`, `pools`) inside `qubesd` in dom0. Does not read guest memory, Xen grant pages, XenStore, or QubesDB.

## c. Path, filename & filesystem safety
- **Checked:** `qubes-core-admin/qubes/vm/qubesvm.py:2980-2997`, `qubes/vm/qubesvm.py:2956-2977`, `qubes/api/admin.py:1272-1292`, `qubes/app.py:1512-1519`.
- **Result:** Clean. `_patch_volume_config` performs no filesystem I/O. Pool names assigned via `_patch_pool_config` (`str(pool)` / `str(pools[name])`) come from `Pool` objects already resolved against `self.app.pools` via `self.app.get_pool()` in `_vm_create`, and VM names are validated by `qubes.vm.validate_name()`.

## d. Protocol framing & escaping
- **Checked:** `qubes-core-admin/qubes/vm/qubesvm.py:2980-2997`, `qubes/api/admin.py:1251-1293`, `qubes/storage/__init__.py:159-167`, `qubes/storage/__init__.py:1110-1121`.
- **Result:** Clean. `_patch_volume_config` performs no protocol parsing, serialization, shell/XML/regex construction, or string escaping. Admin API payload decoding (`ascii`, strict) and parameter splitting occur upstream in `QubesAdminAPI._vm_create`.

## e. Command & option injection (Shell/C/Python)
- **Checked:** `qubes-core-admin/qubes/vm/qubesvm.py:2980-2997`, `qubes/vm/qubesvm.py:2943-2977`.
- **Result:** Clean. No subprocesses, shell calls, `eval`/`exec`, or environment variable handling inside `_patch_volume_config` or its callees.

## f. Policy, authorization & state machine
- **Checked:**
  - `qubes-core-admin/qubes/vm/qubesvm.py:2980-2997` (`_patch_volume_config`),
  - `qubes-core-admin/qubes/vm/qubesvm.py:2943-2977` (`_clean_volume_config`, `_patch_pool_config`),
  - `qubes-core-admin/qubes/api/admin.py:1196-1320` (`admin.vm.Create.*`, `admin.vm.CreateInPool.*`, `_vm_create`),
  - `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy`, `90-admin-default.policy.header`, `admin-global-rwx`, `generate-admin-policy`,
  - `qubes-core-admin/qubes/vm/dispvm.py:318-375` (`DispVM.__init__` volume_config inheritance) and `qubes/storage/__init__.py:184-215`, `560-615`.
- **Result:** Clean for cross-boundary security under Qubes OS defaults.
  - Default qrexec policy denies `admin.vm.CreateInPool.*` to all untrusted qubes (`90-admin-default.policy` includes empty `admin-global-rwx`; in `r43`, `85-admin-backup-restore.policy` grants only `admin.vm.Create.{AppVM,StandaloneVM,TemplateVM}`, not `CreateInPool.*`, and `DispVM.from_appvm()` calls `dispvm.create_on_disk()` with `pool=None, pools=None` so `_patch_volume_config` is not invoked).
  - When a management qube or dom0 does invoke `admin.vm.CreateInPool.*`, `_vm_create` enforces `self.dest.name == "dom0"`, allow-lists `pool:<vol>` keys to `["root", "private", "volatile", "kernel"]`, resolves pool names via `self.app.get_pool()`, enforces `not (pool and pools)`, and fires `admin-permission:admin.vm.CreateInPool.<cls>` before creating the VM.
  - `_patch_volume_config` rejects simultaneous `pool` and `pools` (`lines 2981-2983`), requires `pool or pools` (`line 2984`), filters keys via `_clean_volume_config` (`line 2990`), and delegates to `_patch_pool_config` (`line 2993`), which prevents moving `snap_on_start=True` volumes out of their origin pool.
  - **Non-security functional/edge-case notes observed during caller/callee analysis (not security defects under Qubes defaults):**
    1. `_clean_volume_config` (outside this chunk at `qubes/vm/qubesvm.py:2943-2953`, invoked at line 2990) keeps only 7 keys (`name`, `pool`, `size`, `rw`, `snap_on_start`, `save_on_stop`, `source`) and omits `"ephemeral"`. If dom0 (or a privileged admin qube) explicitly creates a named `DispVM` via `admin.vm.CreateInPool.DispVM` with `pool=`/`pool:volatile=` from a disposable template whose `volatile` volume has `ephemeral=True` while the target pool has `ephemeral_volatile=False`, the per-volume `"ephemeral": True` key copied in `DispVM.__init__` (`qubes/vm/dispvm.py:369-374`) is dropped by `_clean_volume_config`. In `r44`, `DispVM.start()` re-enforces `ephemeral-storage` via `_update_ephemeral_storage()`, though standalone per-volume `ephemeral=True` without the `ephemeral-storage` feature would still be dropped on `CreateInPool.DispVM`. This requires dom0 or an explicitly privileged management qube with `admin.vm.CreateInPool.DispVM` and cannot be triggered by an untrusted qube under Qubes OS defaults.
    2. Line 2992 (`if pool is not None or pools is not None:`) is redundant with line 2984 (`assert pool or pools`) when assertions are enabled, and if Python runs with `-O` (assertions stripped), calling `_patch_volume_config(vc)` with `pool=None, pools=None` silently returns cleaned dicts; however both callers (`qubes/vm/qubesvm.py:2238` and `2313`) already guard calls with `if pool or pools:`.

## g. Network & firewall
- **Checked:** `qubes-core-admin/qubes/vm/qubesvm.py:2978-2997`.
- **Result:** Clean / not applicable. Storage volume configuration helper only; no networking, firewall, nftables, routing, DNS, or proxy logic.

## h. Error paths & resource exhaustion
- **Checked:** `qubes-core-admin/qubes/vm/qubesvm.py:2980-2997`, `qubes/vm/qubesvm.py:2232-2259`, `qubes/api/admin.py:1314-1319`.
- **Result:** Clean.
  - Loop iterates over `volume_config.items()` (bounded to 4 standard volumes: `root`, `private`, `volatile`, `kernel`, or small fixed custom volume set). No unbounded allocation, recursion, or blocking I/O.
  - If `_patch_pool_config` raises `qubes.exc.QubesException` (e.g. `pool:root=<other>` on an AppVM), `self.volume_config` is not partially overwritten because assignment `self.volume_config = _patch_volume_config(...)` happens only upon return; `_vm_create` catches the exception (`qubes/api/admin.py:1317-1319`) and removes `vm` from `self.app.domains` without calling `self.app.save()`. Note that `os.makedirs(self.dir_path, ...)` ran at `qubes/vm/qubesvm.py:2236` before `_patch_volume_config`, so an empty VM directory can remain if `_patch_volume_config` raises (outside this chunk, and unreachable by untrusted qubes under defaults).
  - Under `CreateInPool.*` with `pool:kernel=<non-kernel-pool>` (privileged/admin caller only; not allowed by default), `_patch_pool_config` would assign `config["pool"]` to a non-`LinuxKernel` pool, after which `Storage(self)` / `create()` fails cleanly (e.g. `FileVolume.create()` asserts `size > 0` or `ThinVolume` fails) and rolls back the domain entry.

## i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubesvm.py`, `_patch_volume_config`, `_patch_pool_config`, `_clean_volume_config`, `CreateInPool`, `volume_config`, and `ephemeral`.
- **Result:** Clean. No historical QSB or prior advisory in `history.tsv` or `ref/tracker/` targets `_patch_volume_config`. Related storage/backup entries (`ADV:67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore`, `ADV:76-MEDIUM-OPTIN-zfs-dom0-zpool-import-mounts-qube-pools`, `AUDIT:upstream-delta-2026-12-14`, `AUDIT:upstream-delta-2026-12-22`) concern unrelated subsystems (SR-IOV, ZFS import, power state/memory reporting).
- **r44 comparison:** `qubes-core-admin/qubes/vm/qubesvm.py:3469-3486` in `r44` is byte-for-byte identical to `r43` lines 2980-2997 (as are `_clean_volume_config` at 3432-3442 and `_patch_pool_config` at 3445-3466). Note that `r44`'s `85-admin-backup-restore.policy` adds `admin.vm.CreateInPool.{AppVM,StandaloneVM,TemplateVM}` for `@tag:backup-restore-mgmt`, whereas `r43` does not; even with `CreateInPool` enabled for paranoid backup restore in `r44`, `_vm_create` validates all pool names via `self.app.get_pool()` and allow-lists volume names, and backup restore does not grant `CreateInPool.DispVM`.
