## LEAD Q43-D-0038-01 | qubes-core-admin/qubes/app.py:614 | Persistent 7-day system-wide Disposable VM creation DoS via `_recent_dispids` exhaustion

- **Trust boundary & call chain**: `guest -> dom0` (any untrusted AppVM with a default disposable template -> `qubesd` in `dom0`, blocking Disposable VM creation for all qubes and `dom0`).
  - `qubes-core-admin/qubes-rpc-policy/90-default.policy:41,48,52,59,102,131,135` (`@anyvm @dispvm allow` for `qubes.GetImageRGBA`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.VMShell`, `qubes.VMExec`, `qubes.VMExecGUI`)
  - `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:309-313` / `qubes-core-qrexec/daemon/qrexec-daemon-common.c:138-140` -> `admin.vm.CreateDisposable` (`qubes/api/admin.py:1322-1355`)
  - `DispVM.from_appvm` (`qubes/vm/dispvm.py:761-794`) -> `DispVM.gen_disposable` (`818-842`) -> `Qubes.add_new_vm` (`qubes/app.py:1416-1439`) -> `DispVM.__init__` (`qubes/vm/dispvm.py:334-335`) -> `VMCollection.get_new_unused_dispid` (`qubes/app.py:614-635`)
  - On normal exit (`DispVM.on_domain_shutdown`, `qubes/vm/dispvm.py:685-694`) OR on fast startup failure such as `QubesMemoryError` (`DispVM.start`, `qubes/vm/dispvm.py:989-1010` -> `QubesVM.start` `qubes/vm/qubesvm.py:1473-1475` -> `QubesVM.kill` raising `QubesVMNotStartedError` -> `DispVM._delete_domain`, `qubes/vm/dispvm.py:965`) -> `VMCollection.__delitem__` (`qubes/app.py:560-570`) pins `vm.dispid` in `self._recent_dispids` for 7 days (`qubes/app.py:456-457`).
- **Attacker control, vulnerable code, and failure mode**:
  An untrusted AppVM can invoke `@dispvm` qrexec services without user prompts under default policy, driving DispVM creation and deletion. Once a handful of concurrent DispVMs occupy free RAM, subsequent concurrent `@dispvm` requests allocate a new `dispid` in `CreateDisposable`, fail immediately in `DispVM.start` before Xen domain spawn, and invoke `_delete_domain()` -> `VMCollection.__delitem__`, recording each never-booted `dispid` in `_recent_dispids` for 7 days (`604,800` seconds). `get_new_unused_dispid` performs only `int(max_dispid**0.5) = 100` random draws (`max_dispid = 10000`, `qubes/config.py:97`) with no eviction of the oldest entry when the pool is saturated, raising `LookupError` persistently across the entire system even after the attacking AppVM is shut down or removed (until `qubesd` restarts or 7 days elapse). In `r43`, `randrange(max_dispid)` also includes `0` while `__delitem__:569` checks truthiness (`if getattr(vm, "dispid", None):`), so `disp0` is never added to `_recent_dispids` (and receives `10.138.0.0` via `vmid_to_ipv4`), leaving a 99.0% failure rate (`0.9999**100`) and forcing immediate reuse of `disp0` once `1..9999` are pinned; in `r44` (`randrange(1, max_dispid)`), saturation reaches 100% failure.

```python
# qubes-core-admin/qubes/app.py:454-457
        # Recently used disposable IDs: dispid -> destroy seconds since epoch
        self._recent_dispids = {}
        # Avoid reuse of disposable IDs for one week
        self._no_dispid_reuse_period = 7 * 24 * 60 * 60

# qubes-core-admin/qubes/app.py:569-570
        if getattr(vm, "dispid", None):
            self._recent_dispids[getattr(vm, "dispid")] = int(time.monotonic())

# qubes-core-admin/qubes/app.py:614-635
    def get_new_unused_dispid(self):
        for _ in range(int(qubes.config.max_dispid**0.5)):
            dispid = random.SystemRandom().randrange(qubes.config.max_dispid)
            if not any(getattr(vm, "dispid", None) == dispid for vm in self):
                if dispid in self._recent_dispids:
                    delta_secs = (
                        int(time.monotonic()) - self._recent_dispids[dispid]
                    )
                    if delta_secs < self._no_dispid_reuse_period:
                        continue
                    del self._recent_dispids[dispid]
                    self.app.log.debug(
                        "Reused dispID {} after {} hours".format(
                            dispid, delta_secs / 60 / 60
                        )
                    )
                return dispid
        raise LookupError(
            ("https://xkcd.com/221/", "http://dilbert.com/strip/2001-10-25")[
                random.randint(0, 1)
            ]
        )
```

- **Preconditions & unverified assumptions**:
  - Default Qubes OS configuration: attacker is a compromised AppVM whose `default_dispvm` is set (default) and default `90-default.policy` permits `@anyvm @dispvm allow` without prompt.
  - Unverified assumption: exact wall-clock throughput of `CreateDisposable` + failed `Start` (`create_on_disk` + `app.save()` + `remove_from_disk()` + `app.save()` per iteration) on a live system; each cycle touches `qubes.xml` and storage snapshots, so saturating ~9,900 IDs requires sustained calls (minutes to tens of minutes) rather than milliseconds.
- **Decisive verification observation**:
  Populate `app.domains._recent_dispids` with 9,999 active timestamps within `_no_dispid_reuse_period` (or trigger repeated `DispVM` create/start-fail cleanup cycles) and invoke `app.domains.get_new_unused_dispid()` (and `admin.vm.CreateDisposable` from dom0); verify that allocation fails with `LookupError` (or in `r43`, fails ~99% of calls and otherwise repeatedly returns `dispid == 0` without recording `0` in `_recent_dispids`) and remains broken after the triggering qube is halted, until `qubesd` restarts or 7 days elapse.
- **Duplicate check**:
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/`: **new**. Related merged PR `QubesOS/qubes-core-admin#1005` (`qubes-issues#11348`) added halted-DispVM cleanup on failed start (`qubes/vm/dispvm.py:1007-1009`), which feeds deleted `dispid`s into `_recent_dispids`; no prior report covers 7-day `_recent_dispids` exhaustion / persistent `LookupError` DoS.
- **Other tree (`r44`) status**:
  **Present in `r44`** (`qubes-core-admin/qubes/app.py:731-734, 846-847, 891-912`). `r44` changed `randrange(qubes.config.max_dispid)` to `randrange(1, qubes.config.max_dispid)` (removing `dispid == 0`), so saturating all 9,999 IDs in `r44` causes a 100% deterministic `LookupError` lockout for 7 days.
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/app.py:VMCollection.get_new_unused_dispid`: checked top hits `VMCollection.get_new_unused_qid` (`607-612`, scans live qids deterministically without a cooldown map, clean), `QubesAdminAPI.create_disposable` (`admin.py:1322-1355`, no per-source rate limit), `DispVM.gen_disposable` (`dispvm.py:817-842`, calls `add_new_vm`), `Storage.unused_frontend` (`storage/__init__.py:871-876`, deterministic scan over active frontends, clean), `BlockDeviceExtension.find_unused_frontend` (`ext/block.py:499-519`, deterministic scan, clean).
  - `qubesidx.py query "disposable VM id reuse cooldown exhaustion LookupError"`: confirmed `r44` `VMCollection.get_new_unused_dispid` (`891-912`) and `VMCollection.__delitem__` (`837-847`) carry the exact same pattern; no other repo implements a cooldown-pinned ID allocator.
- **Confidence**: `medium` — the code path from an untrusted AppVM under default `90-default.policy` to `_recent_dispids` saturation and persistent 7-day `LookupError` is completely verified in source, but practical attack duration depends on live dom0 storage/XML save latency across ~9,900 cycles and lacks rate-limit/resource-exhaustion testing on live hardware.

---

## LEAD Q43-D-0038-02 | qubes-core-admin/qubes/app.py:711 | Path traversal and dom0 file-existence oracle in `validate_kernel` via `default_kernel` (and `.`/`..` gap on `vm.kernel`)

- **Trust boundary & call chain**:
  1. `MgmtVM/GuiVM -> dom0` (opt-in delegated admin/GUI qube granted `admin.property.Set+default_kernel` or `admin-global-rwx` -> `qubesd` in `dom0`):
     - `admin.property.Set` (`qubes/api/admin.py:303-320`) -> `qubes.property.sanitize` (`qubes/__init__.py:409-443`, allows all `string.printable` including `/`, `.`, `..`)
     - `Qubes.default_kernel` (`qubes/app.py:884-888`, has **no** setter) -> `Qubes.on_property_pre_set_default_kernel` (`qubes/app.py:1836-1842`) -> `validate_kernel` (`qubes/app.py:711-735`).
     - Downstream path consumers for every VM inheriting `default_kernel` (bypassing `_setter_kernel`): `Storage.kernels_dir` (`qubes/storage/__init__.py:680-694`), `LinuxModules.kernels_dir`/`path`/`vmlinuz`/`initramfs` (`qubes/storage/kernels.py:55-80`), `QubesVM.kernel_path`/`initramfs_path` (`qubes/vm/qubesvm.py:2015-2041`), and `_default_kernelopts` (`qubes/vm/qubesvm.py:297-327`, reads `<kernels_dir>/default-kernelopts-{pci,nopci}.txt` into Xen `<cmdline>`).
  2. `backup-restore-mgmt -> dom0` (default paranoid backup restore policy `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:17`, allowing untrusted `@tag:backup-restore-mgmt` to call `admin.vm.property.Set+kernel` on `@tag:backup-restore-in-progress`):
     - `admin.vm.property.Set` (`qubes/api/admin.py:296-320`) -> `_setter_kernel` (`qubes/vm/qubesvm.py:69-81`, rejects `"/" in value` only, allowing `"."` and `".."`) -> `QubesVM.on_property_pre_set_kernel` (`qubes/vm/qubesvm.py:1276-1279`) -> `validate_kernel` (`qubes/app.py:711-735`).
- **Attacker control, vulnerable code, and failure mode**:
  `validate_kernel` joins `kernel` directly onto `/var/lib/qubes/vm-kernels` with `os.path.join` without rejecting path separators (`/`), dot segments (`.`/`..`), checking `realpath` containment under `/var/lib/qubes/vm-kernels`, or verifying `os.path.isfile` on `vmlinuz`. Because `Qubes.default_kernel` has no setter, any caller permitted `admin.property.Set+default_kernel` can supply an absolute path (`/any/dom0/path`) or `../` traversal:
  1. Distinct error messages (`"Kernel '...' not installed"` when `os.path.exists(dirname)` is false vs `"Kernel '...' not properly installed: missing 'vmlinuz' file"` when true) expose an arbitrary dom0 filesystem existence oracle.
  2. If any dom0 directory outside `/var/lib/qubes/vm-kernels` contains an entry named `vmlinuz` (regular file, symlink, or even a subdirectory since `os.path.exists` is used instead of `os.path.isfile`, e.g., copied into `/home/user/QubesIncoming/...`), `validate_kernel` accepts it and every VM using `default_kernel` resolves `vmlinuz`, `initramfs`, `modules.img`, and `default-kernelopts-{pci,nopci}.txt` from that outside path without invoking `_setter_kernel`.
  3. On `vm.kernel`, `_setter_kernel` blocks `/` but permits `"."` and `".."`, letting `@tag:backup-restore-mgmt` probe `/var/lib/qubes/vmlinuz` and `/var/lib/qubes/vm-kernels/vmlinuz` via `validate_kernel`.

```python
# qubes-core-admin/qubes/app.py:711-735
def validate_kernel(obj, property_name: str, kernel: str) -> None:
    """Helper function to validate existence of specific kernel"""
    if not kernel:
        return
    dirname = os.path.join(
        qubes.config.qubes_base_dir,
        qubes.config.system_path["qubes_kernels_base_dir"],
        kernel,
    )
    if not os.path.exists(dirname):
        raise qubes.exc.QubesPropertyValueError(
            obj,
            obj.property_get_def(property_name),
            kernel,
            "Kernel {!r} not installed".format(kernel),
        )
    for filename in ("vmlinuz",):
        if not os.path.exists(os.path.join(dirname, filename)):
            raise qubes.exc.QubesPropertyValueError(
                obj,
                obj.property_get_def(property_name),
                kernel,
                "Kernel {!r} not properly installed: "
                "missing {!r} file".format(kernel, filename),
            )
```

- **Preconditions & unverified assumptions**:
  - Full arbitrary path traversal / dom0 existence oracle requires `admin.property.Set+default_kernel`, which is **not** granted to ordinary AppVMs under default `90-admin-default.policy` (`include/admin-global-rwx` is empty by default); it applies only in opt-in GuiVM / delegated management VM deployments granting `admin.property.Set` (or `+default_kernel`).
  - Under default paranoid backup restore (`85-admin-backup-restore.policy:17`), `_setter_kernel` confines traversal to `.` and `..` (`/var/lib/qubes/vm-kernels` and `/var/lib/qubes`), which do not contain `vmlinuz` on a stock system.
- **Decisive verification observation**:
  Call `admin.property.Set+default_kernel` with an existing dom0 path (e.g., `/etc/passwd`) versus a non-existent path and observe the distinct error messages (`missing 'vmlinuz' file` vs `not installed`); further test setting `default_kernel` to a temporary directory outside `/var/lib/qubes/vm-kernels` containing a `vmlinuz` file (or directory) and confirm `validate_kernel` accepts it and `vm.kernel_path` resolves outside `/var/lib/qubes/vm-kernels`. Also verify `vm.kernel = ".."` passes `_setter_kernel` and reaches `validate_kernel` resolving to `/var/lib/qubes`.
- **Duplicate check**:
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/advisories/`: **new**. Not covered by `ADV:02` (paranoid restore tags), `ADV:21` (appicons path traversal), or `QSB-066` (libvirt XML injection).
- **Other tree (`r44`) status**:
  **Present in `r44`** (`qubes-core-admin/qubes/app.py:988-1012` for `validate_kernel` and `1209-1213` for `Qubes.default_kernel` are identical; `qubes/vm/qubesvm.py:69-81` `_setter_kernel` is also identical).
- **Cross-repo variant check**:
  - `qubesidx.py similar r43:qubes-core-admin/qubes/app.py:validate_kernel`: checked `_setter_kernel` (`qubes/vm/qubesvm.py:69-81`, missing `.`/`..` check and not wired to `Qubes.default_kernel`), `Storage.kernels_dir` (`qubes/storage/__init__.py:679-694`, blindly joins `self.vm.kernel`), `QubesVM._default_kernelopts` (`qubes/vm/qubesvm.py:297-333`, blindly joins `self.kernel` and reads `default-kernelopts-*.txt`), `Qubes.on_property_pre_set_default_kernel` (`qubes/app.py:1836-1842`), `qubes/storage/file.py:_check_path` (`735-739`, internal volume paths derived from validated VM names).
  - `qubesidx.py query "os.path.join kernel path traversal validation"`: checked `qubes/storage/kernels.py:LinuxModules.kernels_dir` (`54-59`) and `_check_path` (`238-243`, same `os.path.join` + `os.path.exists` relying on `validate_kernel`), `qubes/ext/custom_persist.py:_check_value_path` (`57-60`, guest-side path config, not dom0 fs), `qubes-core-qrexec/qrexec/policy/admin.py:_get_path` (`309-323`, validates filenames), and `qubes-core-qubesdb` `verify_path` (C QubesDB key validation).
- **Confidence**: `medium` — path traversal and existence oracle in `validate_kernel` via `default_kernel` are directly verified in both `r43` and `r44`, and `qubes/tests/vm/qubesvm.py:159-162` confirms path separators in kernel names are intentionally disallowed, but full exploitation requires an opt-in delegated Admin API policy granting `admin.property.Set` (`default_kernel`) rather than default AppVM permissions.
