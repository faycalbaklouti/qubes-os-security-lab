# Second-Pass Bug-Class Checklist — Chunk Q44-G-0087

Chunk: `Q44-G-0087` | tree: `r44` | class: `G` | 76 lines | 3 functions
Files reviewed in full in source order:
- `qubes-core-admin/linux/aux-tools/cleanup-dispvms:1-12` (`main`, lines 5-10; module-level call line 12)
- `qubes-core-admin/linux/aux-tools/preload-dispvm:1-64` (`get_preload_max`, lines 15-22; `main`, lines 25-60; entrypoint lines 63-64)

## a. C memory & integer safety
- **Checked**: Both files are pure Python 3 scripts with no C code, no `ctypes`, no `struct`, and no raw buffer operations. Inspected every numeric conversion and comparison:
  - `cleanup-dispvms:1-12`: no integer conversions or arithmetic.
  - `preload-dispvm:21-22` (`get_preload_max`): `value = qube.features.get("preload-dispvm-max", None); return int(value) if value else value`.
  - `preload-dispvm:29,37,39,40,50-55`: truthiness and `is not None` checks on `global_max` and `get_preload_max(qube)`.
- **Found**:
  - **LEAD Q44-G-0087-01** (`preload-dispvm:22`, called from `preload-dispvm:29,37,40,54`): `int(value)` has no string-length cap and no `ValueError` handling. On Python 3.11+ (`sys.get_int_max_str_digits() == 4300`), an AppVM `preload-dispvm-max` feature of >=4,301 ASCII digits passes `qubes/api/admin.py:1550` (`buffer_size = 65536` at `qubes/api/__init__.py:383`) and `qubes/vm/mix/dvmtemplate.py:242-246` (`value.isdigit()`), persists in `qubes.xml`, and persistently crashes `preload-dispvm` at boot before any disposable template is preloaded (and breaks `internal.SuspendPre`/`SuspendPost` via the identical copy at `qubes/vm/dispvm.py:98-137`).
  - Minor type-annotation note (clean): when `preload-dispvm-max` is `""`, `get_preload_max()` returns `""` (not `None`/`0`), which is falsy and not `None`, matching `qubes/vm/dispvm.py:105-106` and `qubes/tests/vm/dispvm.py:309`.
  - Dom0-only note (clean under cross-boundary model): `AdminVM.on_feature_pre_set_preload_dispvm_max` (`qubes/vm/adminvm.py:486-509`) skips validation entirely if `app.default_dispvm is None`, allowing non-digit strings on `dom0`; only dom0 or a global-rwx admin caller can set features on `dom0`.

## b. Shared memory & double-fetch
- **Checked**: Neither script accesses Xen grant pages, vchan shared rings, X11 SHM, QubesDB directly, or XenStore directly; both communicate only over `/var/run/qubesd.sock` via `qubesadmin.Qubes()`. Checked TOCTOU windows:
  - `cleanup-dispvms:7-10`: `vm.is_running()` then `del app.domains[vm.name]`. Server-side `QubesAdminAPI.vm_remove` (`qubes/api/admin.py:1804`) holds `self.dest.startup_lock` and `VMCollection.__delitem__` (`qubes/app.py:839`) re-verifies `vm.is_halted()`, preventing deletion of a running VM.
  - `preload-dispvm:37,40,54`: `get_preload_max(qube)` is read during list comprehension and again when formatting `msg`, while `qubesd` independently reads `preload-dispvm-max` inside `on_domain_preload_dispvm_used`. Not a security TOCTOU.
  - `preload-dispvm:48-60`: concurrent `ThreadPoolExecutor` dispatch causes multiple `admin.vm.CreateDisposable+preload` handlers inside `qubesd` (`qubes/vm/mix/dvmtemplate.py:553-597`) to read `/var/run/qubes/qmemman-avail-mem` concurrently before sibling preloads consume RAM, compounding memory oversubscription in **LEAD Q44-G-0087-02**.
  - Dom0-only boot race note (non-security reliability): `qubes-core.service` (`startup-misc.sh:11` -> `cleanup-dispvms`) and `qubes-preload-dispvm.service` (`preload-dispvm`) have no `Before=`/`After=` ordering between them (`linux/systemd/qubes-core.service`, `linux/systemd/qubes-preload-dispvm.service`), and `DVMTemplateMixin.on_domain_loaded` (`qubes/vm/mix/dvmtemplate.py:114-121`) schedules async `dispvm.cleanup()` at `qubesd` startup. Concurrent deletion or creation of halted `auto_cleanup=True` disposables can cause `cleanup-dispvms` to raise `KeyError`/`QubesVMNotFoundError` or delete a freshly created preloaded `DispVM` between `app.save()` and `dispvm.start()` (`qubes/vm/dispvm.py:1039-1042`). Not triggerable across a trust boundary by an untrusted qube.

## c. Path, filename & filesystem safety
- **Checked**:
  - `cleanup-dispvms:1-12` and `preload-dispvm:1-64`: no filesystem reads, writes, path construction, symlinks, temp files, or permission changes.
  - Packaging and installation checked in `qubes-core-admin/linux/aux-tools/Makefile:6-7` and `qubes-core-admin/rpm_spec/core-dom0.spec.in:540-541`: installed in root-owned `/usr/lib/qubes/`.
  - Shebangs checked: `cleanup-dispvms:1` (`#!/usr/bin/python3`) and `preload-dispvm:1` (`#!/usr/bin/env python3`, mangled to `#!/usr/bin/python3` during RPM build and invoked under systemd with trusted dom0 `PATH`).
- **Found**: Clean.

## d. Protocol framing & escaping
- **Checked**:
  - `cleanup-dispvms:10`: `del app.domains[vm.name]` calls `QubesLocal.qubesd_call(vm.name, "admin.vm.Remove")`. VM names are strictly restricted by `qubesd` (`[a-zA-Z][a-zA-Z0-9_.-]*`), preventing header/NUL/space injection.
  - `preload-dispvm:56`: `print(repr(msg))` escapes newlines and control characters before writing to systemd journal stdout.
  - `preload-dispvm:57`: `qube.qubesd_call(qube.name, "admin.vm.CreateDisposable", "preload")` passes hardcoded method and arg strings and a `qubesd`-validated VM name with no payload.
  - Thread safety of `QubesLocal.qubesd_call` inside `ThreadPoolExecutor` (`preload-dispvm:48-60`): verified in `qubesadmin/app.py:921-988` that each call without `payload_stream` opens and closes an independent `AF_UNIX` socket with no shared socket state (and `cache_enabled` defaults to `False`).
- **Found**: Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked**:
  - `cleanup-dispvms:1-12` and `preload-dispvm:1-64`: no `subprocess`, `os.system`, `popen`, `eval`, `exec`, CLI argument parsing, or untrusted environment variable consumption.
  - Caller `startup-misc.sh:11` invokes `/usr/lib/qubes/cleanup-dispvms` with no arguments; `qubes-preload-dispvm.service:9` invokes `/usr/lib/qubes/preload-dispvm` with no arguments.
- **Found**: Clean.

## f. Policy, authorization & state machine
- **Checked**:
  - Execution context: both scripts run in dom0 over `/var/run/qubesd.sock` (`qubes-core.service` as `root`; `qubes-preload-dispvm.service` as `root` with `Group=qubes`), so they hold full dom0 Admin API privileges and bypass qrexec policy.
  - Guest `qubes.FeaturesRequest` / `qubes.NotifyTools` paths (`qubes/api/misc.py:42-124`, `qubes/ext/core_features.py`, `qubes/ext/supported_features.py`, `qubes/ext/windows.py`, `qubes/ext/services.py`): confirmed no ordinary guest can set `preload-dispvm-max` via `FeaturesRequest` or `NotifyTools`. (`supported_features.py:76` omits the template-only check for `supported-rpc.*`, allowing an AppVM to advertise `supported-rpc.* = 1` on itself, but it cannot override a template's value to false or set `preload-dispvm-max`.)
  - Default qrexec policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:5,18,20` and `qubes/ext/admin.py:30-35`: `PROHIBITED_FEATURES` blocks `preload-dispvm`, `preload-dispvm-completed`, `preload-dispvm-in-progress`, and `deferred-netvm-original`, but does **not** block `preload-dispvm-max`. `85-admin-backup-restore.policy` allows `@tag:backup-restore-mgmt` wildcard `admin.vm.property.Set *` and `admin.vm.feature.Set *` on `@tag:backup-restore-in-progress` (while not allowing `admin.vm.Create.DispVM`).
  - `preload-dispvm:30-44` boolean filter logic for `(qube == default_dispvm, global_max, local_max)`: verified all combinations against `qubes/vm/mix/dvmtemplate.py:653-701` and `qubes/tests/vm/dispvm.py:301-345`; precedence matches intended semantics (`dom0` global `preload-dispvm-max` overrides `default_dispvm`'s local setting whenever set, including `""` or `"0"`).
- **Found**:
  - **LEAD Q44-G-0087-02** (`preload-dispvm:30-60`): `main()` unconditionally calls `admin.vm.CreateDisposable+preload` on every `AppVM` with `template_for_dispvms=True` and truthy `preload-dispvm-max`, without excluding `restored-from-backup-*` qubes or bounding the requested count. Because neither `85-admin-backup-restore.policy` nor `qubesadmin/backup/dispvm.py:finalize_tags()` strips `preload-dispvm-max`, an untrusted backup restored with `qvm-backup-restore --paranoid-mode` (which restores `template_for_dispvms` and `preload-dispvm-max` verbatim at `qubesadmin/backup/restore.py:2111-2146`) survives restore and causes `preload-dispvm:main` on the next reboot to auto-boot hidden (`internal=True`) disposables running the untrusted restored `private` volume without user action (mid-restore boot is blocked by `BackupRestoreExtension.on_domain_pre_start` because `DispVM.__init__` clones `backup-restore-in-progress`; post-restore boot after `finalize_tags()` is NOT blocked).

## g. Network & firewall
- **Checked**: Neither script configures interfaces, routes, DNS, or nftables/iptables rules directly.
- **Found**: No direct network/firewall rule defect in chunk `Q44-G-0087`. Indirect interaction under **LEAD Q44-G-0087-02**: preloaded disposables booted by `preload-dispvm:main` from a restored untrusted AppVM inherit that AppVM's `netvm` (default `default_netvm`, typically `sys-firewall`) and run until `qubes.WaitForRunningSystem` and `qubes.WaitForSession` finish before pausing (`qubes/vm/dispvm.py:696-769`), giving untrusted restored code network access if `netvm` is set.

## h. Error paths & resource exhaustion
- **Checked**:
  - `cleanup-dispvms:5-10`: no `try/except` around `for vm in app.domains:` or `del app.domains[vm.name]`. One `KeyError` (after `clear_cache()`), `QubesVMNotFoundError`, `QubesVMInUseError`, or `QubesVMNotHaltedError` aborts cleanup of remaining disposables. Dom0-only boot reliability issue (not untrusted-qube triggerable).
  - `preload-dispvm:21-22,29-44`: unhandled `ValueError` in `get_preload_max()` aborts the comprehension before any template is preloaded (**LEAD Q44-G-0087-01**).
  - `preload-dispvm:48-60`: concurrent `ThreadPoolExecutor` dispatch with no per-template preload cap allows an untrusted paranoid-mode backup (or scoped `admin-local-rwx` caller) setting a high `preload-dispvm-max` (e.g. `"100"`) or multiple restored AppVMs to exhaust all host memory above `preload-dispvm-threshold` at boot (**LEAD Q44-G-0087-02**).
  - `preload-dispvm:60`: `await asyncio.gather(*tasks)` without `return_exceptions=True` exits non-zero if any single template raises (e.g. missing preload RPCs), though `ThreadPoolExecutor.__exit__` waits for already-submitted calls. Dom0 reliability note.
- **Found**: **LEAD Q44-G-0087-01** and **LEAD Q44-G-0087-02**.

## i. Historical QSB & duplicate check
- **Checked**: Searched `/srv/lanes/qubeswave/history.tsv` (all 636 entries) and `/srv/lanes/qubeswave/ref/tracker/` (advisories, audits, patches, verification ledgers, `docs/submissions.md`).
- **Found**:
  - No historical QSB covers `cleanup-dispvms` or `preload-dispvm`.
  - **LEAD Q44-G-0087-01** relates to prior tracker item `L2` (`ref/tracker/audit/phase1/core-admin.md:95`, advisory `11-LOW-dom0-qubesd-startup-and-save-failures.md`, unsent tracker patch `patches/verified/post-saturation/pass2-unified/qubes-core-admin-main.patch:519-549`), which was **never submitted upstream** and **missed `linux/aux-tools/preload-dispvm:get_preload_max`** (patching only `qubes/vm/dispvm.py:get_preload_max` and `dvmtemplate.py`), and did **not** identify the default-policy paranoid-restore cross-boundary trigger. Still unfixed in both `r44` and `r43`.
  - **LEAD Q44-G-0087-02** corresponds to prior tracker item `H05B-01` (`ref/tracker/verification/adversarial-review/08-third-pass-deep-hunt-ledger.md:107-110`, `02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md`, unsent client patch `11317b`, withdrawn dom0 patch `03-UNSAFE`; mid-restore `H02-05` was explicitly refuted and is NOT claimed here). Upstream PRs `qubes-core-admin#1032` and `qubes-core-admin-client#543` cover only `backup-restore-*` tags, not `preload-dispvm-max`. Still unfixed in both `r44` and `r43`.
