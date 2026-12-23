# Security Audit Findings - Chunk Q44-G-0090

Chunk: `Q44-G-0090` | tree `r44` | `qubes-core-admin/qubes/app.py:890-1784`

---

## LEAD Q44-G-0090-01 | qubes-core-admin/qubes/app.py:891 | Untrusted AppVM can exhaust the 7-day dispid blacklist for persistent system-wide disposable VM DoS

- **Trust boundary & call chain:**
  `guest (any default AppVM) -> dom0 (qubesd / qrexec)` (cross-boundary persistent denial of service affecting dom0 and all other qubes).
  1. Untrusted AppVM invokes any `@dispvm`-allowed qrexec service (`qubes.VMShell`, `qubes.VMExec`, `qubes.VMExecGUI`, `qubes.GetImageRGBA`, `qubes.OpenURL`, `qubes.OpenInVM`, or `qubes.StartApp`), all permitted without prompt by `qubes-core-admin/qubes-rpc-policy/90-default.policy:57,64,68,74,102,131,135` (`@anyvm @dispvm allow`).
  2. `qubes-core-qrexec/daemon/qrexec-daemon-common.c:138-140` (or `qubes-core-qrexec/qrexec/tools/qrexec_policy_exec.py:309-312`) calls `qubesd` `admin.vm.CreateDisposable` as `dom0`.
  3. `qubes-core-admin/qubes/api/admin.py:1752-1786` (`create_disposable`) calls `DispVM.from_appvm(appvm)` (`qubes/vm/dispvm.py:963`) -> `DispVM.gen_disposable()` (`qubes/vm/dispvm.py:1020-1044`) -> `app.add_new_vm(cls, template=appvm, auto_cleanup=True)` (`qubes/app.py:1740-1763`) -> `DispVM.__init__` (`qubes/vm/dispvm.py:377`) -> **`app.domains.get_new_unused_dispid()` (`qubes/app.py:891-912`)**.
  4. When the disposable finishes (`qrexec-daemon-common.c:224-225` `admin.vm.Kill` -> `DispVM.on_domain_shutdown` -> `DispVM._delete_domain`, `dispvm.py:861-869,1150-1161`), **or even faster** when `admin.vm.Start` fails (for example `QubesMemoryError` in `QubesVM.start` at `qubes/vm/qubesvm.py:1618-1631` once the attacker holds enough running disposables to saturate free RAM -> `DispVM.start` catches the error at `dispvm.py:1206-1222` and calls `await self._delete_domain()`), `del self.app.domains[self]` invokes `VMCollection.__delitem__` (`qubes/app.py:846-847`), which records `self._recent_dispids[vm.dispid] = int(time.monotonic())`.
  5. Subsequent calls to `VMCollection.get_new_unused_dispid()` (`qubes/app.py:891-912`) reject every ID in `self._recent_dispids` younger than 7 days (`self._no_dispid_reuse_period = 7 * 24 * 60 * 60`, `qubes/app.py:734`) and give up after 100 random probes with `LookupError`.

- **Attacker-controlled inputs, vulnerable code, and failure mode:**
  Any compromised AppVM with a `default_dispvm` (the default on Qubes OS) controls the rate, concurrency, and lifetime of disposable creations via default-allowed `@anyvm @dispvm` qrexec services (with no per-VM quota or rate limit in `qrexec-daemon` or `qubesd`).

  Vulnerable code (`qubes-core-admin/qubes/app.py:891-912`, plus `732-734` and `846-847`):
  ```python
      # qubes/app.py:732-734
      self._recent_dispids = {}
      # Avoid reuse of disposable IDs for one week
      self._no_dispid_reuse_period = 7 * 24 * 60 * 60

      # qubes/app.py:846-847
      if getattr(vm, "dispid", None):
          self._recent_dispids[getattr(vm, "dispid")] = int(time.monotonic())

      # qubes/app.py:891-912
      def get_new_unused_dispid(self):
          for _ in range(int(qubes.config.max_dispid**0.5)):
              dispid = random.SystemRandom().randrange(1, qubes.config.max_dispid)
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

  `qubes.config.max_dispid` is `10000` (`qubes/config.py:94`), yielding only 9,999 valid IDs (`1..9999`), and `int(max_dispid**0.5)` allows only 100 random attempts with no deterministic scan of remaining IDs and no fallback to evict/reuse the oldest `_recent_dispids` entries when saturated. Once ~9,600-9,999 dispids have been created and deleted (accelerated because even failed-start disposables that never booted a Xen domain are recorded in `_recent_dispids` for 7 days), `get_new_unused_dispid()` fails probabilistically (`(N/9999)^100`) and then deterministically (100% at `N = 9999`) with `LookupError`. Because `_recent_dispids` is global across the entire `Qubes` instance and entries expire only after 7 days (`604,800` s), **all disposable VM creation system-wide** (dom0 user launches, other AppVMs' `OpenInVM`/`OpenURL`/`GetImageRGBA`, `management_dispvm`/Salt, paranoid backup restore, Whonix disposables, and preloading) stays broken for up to 7 days — **even after the compromised AppVM is shut down or deleted** — until `qubesd` is restarted or dom0 is rebooted.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Preconditions: default Qubes OS installation where the compromised AppVM inherits a valid `default_dispvm` and `90-default.policy` permits `@anyvm @dispvm allow` (e.g., `qubes.VMShell` / `qubes.VMExec` / `qubes.GetImageRGBA`). No special permissions, no user prompt, and no opt-in features are required.
  - Unverified assumption: exact wall-clock throughput on a live system to burn 9,999 dispids via failed-start `CreateDisposable` + `Start` (`QubesMemoryError`) cycles (each cycle performs thin-pool snapshot create/remove and `qubes.xml` save in dom0; exact duration depends on dom0 storage pool speed and concurrency, and desktop notifications may alert a present user while the attacker runs, though the 7-day blacklist persists even if the user terminates the attacker mid-exhaustion or if the attack runs unattended).

- **Decisive observation for verification:**
  In a unit or live test against `VMCollection`, simulate creating and removing (or failing startup of) disposables so `len(app.domains._recent_dispids)` approaches/reaches `qubes.config.max_dispid - 1` (9,999) within `< 7 days`, then remove/halt the triggering AppVM and attempt to call `app.domains.get_new_unused_dispid()` or `admin.vm.CreateDisposable` from dom0 or another clean AppVM. Observe deterministic `LookupError` (with the joke URL string) blocking all disposable creation for every caller on the system until `qubesd` restarts or 7 days elapse.

- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` (`advisories/`, `docs/`) for `get_new_unused_dispid`, `_recent_dispids`, `_no_dispid_reuse`, `max_dispid`, `xkcd`, `dilbert`, and `dispid`: **0 hits**. This is a **new** finding.

- **Presence in `r43`:**
  **Yes.** `/srv/lanes/qubeswave/trees/r43/qubes-core-admin/qubes/app.py:455-457,570,614-635` contains the identical 7-day `_no_dispid_reuse_period`, identical `__delitem__` recording, and identical 100-iteration `get_new_unused_dispid()` raising `LookupError` (only difference: `r43` calls `randrange(qubes.config.max_dispid)` starting at 0 instead of 1).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/app.py:VMCollection.get_new_unused_dispid` (top 10):
    - `VMCollection.get_new_unused_qid` (`app.py:884-889`): uses deterministic linear scan over `range(1, max_qid)` with no 7-day reuse blacklist — clean against the persistence blacklist issue.
    - `VMCollection.__init__` (`app.py:728-734`): sets the 7-day `_no_dispid_reuse_period` constant (part of this finding).
    - `QubesAdminAPI.create_disposable` (`admin.py:1744-1786`), `DispVM.can_gen_disposable`, `DispVM.gen_disposable`, `DispVM.from_appvm`, `DVMTemplateMixin.request_preload`, `DVMTemplateMixin.on_domain_preload_dispvm_used`: callers in the same disposable allocation pipeline; no separate random-blacklist allocator found.
    - `AdminVM.xid` (`adminvm.py:174-184`): unrelated (returns 0).
  - `qubesidx.py query --tree r44 "random unused disposable ID pool exhaustion retry LookupError"` (top 10): returned the same core-admin disposable pipeline plus `DispVM.start` (`dispvm.py:1191-1223`, which confirms the fast failed-start auto-delete amplifier) and `linux/aux-tools/preload-dispvm`; no sibling random-ID blacklist allocators exist in other repos.

- **Confidence:** `high` — Full end-to-end call chain verified in source under default Qubes OS policy (`90-default.policy`), deterministic persistent cross-boundary DoS after attacker termination, zero prior duplicates.

---

## LEAD Q44-G-0090-02 | qubes-core-admin/qubes/app.py:988 | validate_kernel and Qubes.default_kernel allow path traversal and dom0 file-existence oracle

- **Trust boundary & call chain:**
  `GuiVM / management domain (with admin.property.Set+default_kernel) -> dom0 (qubesd)` and partially `paranoid backup-restore disposable (@tag:backup-restore-mgmt, with admin.vm.property.Set+kernel) -> dom0 (qubesd)`.
  1. Path A (`default_kernel`, full traversal + arbitrary dom0 file-existence oracle): Caller with `admin.property.Set+default_kernel` (for example `sys-gui` / `sys-gui-gpu` configured with `admin-global-rwx` or a limited management domain) invokes `admin.property.Set+default_kernel` (`qubes/api/admin.py:359-380`). `property.sanitize()` (`qubes/__init__.py:380-414`) accepts all `string.printable` characters including `/` and `.`. `Qubes.default_kernel` (`qubes/app.py:1209-1213`) has **no `setter`** (unlike `QubesVM.kernel`), so `setattr(app, "default_kernel", newvalue)` fires `Qubes.on_property_pre_set_default_kernel` (`qubes/app.py:2137-2143`) -> **`validate_kernel(self, "default_kernel", newvalue)` (`qubes/app.py:988-1012`)**.
  2. Path B (`vm.kernel`, partial `.`/`..` traversal): `@tag:backup-restore-mgmt` (allowed `admin.vm.property.Set *` on `@tag:backup-restore-in-progress` by default in `85-admin-backup-restore.policy:20`) calls `admin.vm.property.Set+kernel`. `_setter_kernel` (`qubes/vm/qubesvm.py:69-81`) rejects only `"/"`, permitting `"."` and `".."`, which pass straight into `validate_kernel(self, name, newvalue)` (`qubes/vm/qubesvm.py:1400-1403`).
  3. If `default_kernel` is set to a traversed path containing a `vmlinuz` file, every VM inheriting `default_kernel` reads `self.kernel` without re-running `_setter_kernel`, propagating the untrusted path into `Storage.kernels_dir` (`qubes/storage/__init__.py:695-699`), `LinuxModules.kernels_dir`/`path`/`vmlinuz`/`initramfs` (`qubes/storage/kernels.py:55-80`), `QubesVM.kernel_path`/`initramfs_path` (`qubes/vm/qubesvm.py:2449-2458`), and `_default_kernelopts` (`qubes/vm/qubesvm.py:321-341`, which opens and reads `<kernels_dir>/default-kernelopts-{pci,nopci}.txt`).

- **Attacker-controlled inputs, vulnerable code, and failure mode:**
  Attacker controls the `kernel` string sent as payload to `admin.property.Set+default_kernel` (arbitrary printable ASCII including `/` and `..`) or `admin.vm.property.Set+kernel` (printable ASCII without `/`, including `.` and `..`).

  Vulnerable code (`qubes-core-admin/qubes/app.py:988-1012` and `1209-1213`):
  ```python
  # qubes/app.py:988-1012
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

  # qubes/app.py:1209-1213
      default_kernel = qubes.property(
          "default_kernel",
          load_stage=3,
          doc="Which kernel to use when not overriden in VM",
      )
  ```

  1. **Arbitrary dom0 file/directory existence oracle (running as `root` in `qubesd`):** Because `os.path.join("/var/lib/qubes", "vm-kernels", "/etc/shadow")` evaluates to `"/etc/shadow"` (and `"../../../../root/.ssh"` traverses out of `vm-kernels`), `validate_kernel` returns `"Kernel '<path>' not installed"` when `os.path.exists(path)` is `False` and `"Kernel '<path>' not properly installed: missing 'vmlinuz' file"` when `os.path.exists(path)` is `True` (it does not even check `os.path.isdir`, so regular files and directories alike are distinguished).
  2. **Kernel directory escape:** If any directory outside `/var/lib/qubes/vm-kernels` on dom0 contains a file named `vmlinuz`, `validate_kernel` accepts the traversed/absolute path and persists it as `default_kernel`, causing VMs inheriting `default_kernel` to load `vmlinuz`/`initramfs`/`modules.img` and read `default-kernelopts-{pci,nopci}.txt` from that outside directory.
  3. On `QubesVM.kernel` (`admin.vm.property.Set+kernel`), `_setter_kernel` only checks `"/" in value` (`qubesvm.py:77`), missing `"."` and `".."`, so `kernel=".."` resolves to `/var/lib/qubes` inside `validate_kernel`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under strict default Qubes OS (no GUI domain and no remote management VM), `include/admin-global-rwx` is empty, so `admin.property.Set+default_kernel` is allowed only to `dom0` itself; Path A therefore requires an opt-in GUI domain (`sys-gui`/`sys-gui-gpu`) or management domain granted `admin.property.Set` (or `admin-global-rwx`).
  - Path B (`admin.vm.property.Set+kernel`) is reachable under default `85-admin-backup-restore.policy` from `@tag:backup-restore-mgmt`, but `_setter_kernel` blocks `"/"`, limiting Path B to `"."` and `".."` (resolving to `/var/lib/qubes/vm-kernels` and `/var/lib/qubes`, neither of which contains `vmlinuz` by default).
  - Unverified assumption: whether any default dom0 directory outside `/var/lib/qubes/vm-kernels` contains a literal `vmlinuz` file; even if none does, the root-privileged dom0 file-existence oracle works unconditionally for any caller with `admin.property.Set+default_kernel`.

- **Decisive observation for verification:**
  Invoke `admin.property.Set+default_kernel` (or call `app.default_kernel = ...`) with `"/etc/shadow"` vs `"/etc/nonexistent_probe_xyz"` and `"../../../../etc/shadow"`. Observe that `validate_kernel` raises `QubesPropertyValueError` with `"missing 'vmlinuz' file"` for existing dom0 files/directories and `"not installed"` for non-existing paths, and accepts `"/tmp/<testdir>"` when `<testdir>/vmlinuz` exists, setting `vm.kernel_path` and `vm.kernelopts` lookup to `/tmp/<testdir>`.

- **Duplicate check:**
  Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`: **0 hits** for `validate_kernel`, `_setter_kernel`, or `default_kernel` path traversal / dom0 path-existence oracle. This is a **new** finding.

- **Presence in `r43`:**
  **Yes.** Identical `validate_kernel` (`r43/qubes-core-admin/qubes/app.py:711-735`) and identical setter-less `default_kernel` (`r43/qubes-core-admin/qubes/app.py:884-888`).

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/app.py:validate_kernel` (top 10):
    - `_setter_kernel` (`qubes/vm/qubesvm.py:69-81`): blocks `"/"`, misses `"."` and `".."` (related weakness noted above).
    - `Storage.kernels_dir` (`qubes/storage/__init__.py:684-699`), `QubesVM.kernel_path` (`qubesvm.py:2431-2449`), `LinuxModules.verify` / `_check_path` (`qubes/storage/kernels.py:148-150,238-243`): downstream consumers of `vm.kernel` that blindly `os.path.join` with no traversal check, relying entirely on `validate_kernel` / `_setter_kernel`.
    - `LinuxKernel.included_in` (`kernels.py:217-222`), `QubesVM.is_kernel_from_vm` (`qubesvm.py:2460-2469`), `Qubes.on_property_pre_reset_default_kernel` (`app.py:2145-2154`): clean.
  - `qubesidx.py query --tree r44 "os.path.join untrusted property path traversal os.path.exists kernel directory"` (top 10):
    - `qubes/storage/file.py:_check_path` (line 678): checks volume image paths constructed from validated VM names — clean.
    - `qubes/ext/custom_persist.py:_check_value_path` (line 57): explicitly validates `os.path.isabs` for guest-side bind-dirs paths — distinct semantics.
    - `qubes-core-qubesdb/client/qdb-client.c:verify_path` (line 363): strict character allowlist `[a-zA-Z0-9_/.:@-]` — clean.
    - `qubes-core-agent-linux/app-menu/qubes-session-autostart:check_file_existence`, `qubes-desktop-linux-common/qubesappmenus/__init__.py:Appmenus._directory_path`, `QubesVM.dir_path`: checked; not kernel-validation siblings.

- **Confidence:** `medium` — Unambiguous missing path-containment validation in `validate_kernel` and missing `_setter_kernel` on `Qubes.default_kernel`, giving a verified dom0 file-existence oracle and kernel-dir escape to any `admin.property.Set+default_kernel` caller; rated `medium` rather than `high` because under strict defaults without an opt-in GUI/management domain, `admin.property.Set` is restricted to `dom0`, while `@tag:backup-restore-mgmt` is constrained to `vm.kernel` where `_setter_kernel` blocks `"/"`.

---

## LEAD Q44-G-0090-03 | qubes-core-admin/qubes/app.py:1533 | Unvalidated XML-1.0 control characters (\x0b/\x0c) in VM text properties permanently break Qubes.save() and qubesd SIGTERM exit via paranoid backup restore

- **Trust boundary & call chain:**
  `untrusted backup / paranoid backup-restore disposable (@tag:backup-restore-mgmt) -> dom0 (qubesd)` (cross-boundary persistent DoS on all `qubesd` persistence operations and daemon shutdown).
  1. During `qvm-backup-restore --paranoid-mode`, dom0 assigns `@tag:backup-restore-mgmt` to the untrusted restore disposable and `@tag:backup-restore-in-progress` to newly created VMs. Under default `qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:20`, `@tag:backup-restore-mgmt` is allowed `admin.vm.property.Set *` targeting `@tag:backup-restore-in-progress`.
  2. A compromised backup-restore disposable (or crafted backup triggering `admin.vm.property.Set+kernelopts` or `+bootmode`) sends payload containing `\x0b` (VT) or `\x0c` (FF) to `qubes/api/admin.py:352-380` (`vm_property_set` -> `_property_set`).
  3. `property.sanitize()` (`qubes/__init__.py:380-414`) validates `all(x in string.printable for x in untrusted_newvalue)`; Python's `string.printable` includes `\x0b` and `\x0c`. Neither `_setter_kernelopts` (`qubes/vm/qubesvm.py:84-98`, checks only `len(value) > 512`) nor `bootmode` (`qubes/vm/qubesvm.py:816-822`, no setter) rejects `\x0b`/`\x0c`.
  4. `admin.py:379` executes `setattr(dest, self.arg, newvalue)`, mutating `qubesd`'s live in-memory `dest` object **before** calling `self.app.save()` (`admin.py:380`).
  5. **`Qubes.save()` (`qubes/app.py:1533-1574`)** acquires `self.__locked_fh` (`app.py:1548-1549`) and invokes `lxml.etree.ElementTree(self.__xml__()).write(...)` (`app.py:1558`) -> `Qubes.__xml__()` (`app.py:1508-1528`) -> `vm.__xml__()` -> `PropertyHolder.xml_properties()` (`qubes/__init__.py:758`, `element.text = value`). `lxml.etree` raises `ValueError: All strings must be XML compatible: Unicode or ASCII, no NULL bytes or control characters`.
  6. Because `dest`'s in-memory property is never rolled back and `Qubes.__xml__()` serializes all domains together on every save, **every subsequent `Qubes.save()` in `qubesd` for every qube on the system fails with `ValueError`**, and **`qubesd`'s `SIGTERM`/`SIGINT` `sighandler` (`qubes/tools/qubesd.py:24-30`) calls `app.save()` at line 26 before `loop.stop()` at line 30**, preventing even a clean `qubesd` shutdown/restart.

- **Attacker-controlled inputs, vulnerable code, and failure mode:**
  Attacker (compromised `@tag:backup-restore-mgmt` disposable during paranoid restore, or any VM with `admin.vm.property.Set` / `admin.property.Set`) supplies `b"\x0b"` or `b"\x0c"` in the payload of `admin.vm.property.Set+kernelopts` (or `+bootmode`).

  Vulnerable code (`qubes-core-admin/qubes/app.py:1508-1528` and `1533-1574`, coupled with `qubes/__init__.py:409` and `qubes/api/admin.py:379-380`):
  ```python
  # qubes/app.py:1522-1528
          domains = lxml.etree.Element("domains")
          for vm in self.domains:
              domains.append(vm.__xml__())
          element.append(domains)

          return element

  # qubes/app.py:1548-1574
          if not self.__locked_fh:
              self._acquire_lock(for_save=True)

          with qubes.utils.replace_file(
              self._store,
              permissions=0o660,
              close_on_success=False,
              logger=self.log,
              log_level=log_level,
          ) as fh_new:
              lxml.etree.ElementTree(self.__xml__()).write(
                  fh_new, encoding="utf-8", pretty_print=True
              )
              with suppress(KeyError):  # group not found
                  os.fchown(fh_new.fileno(), -1, grp.getgrnam("qubes").gr_gid)

          # update stored mtime, in case of multiple save() calls without
          # loading qubes.xml again
          self.__load_timestamp = os.path.getmtime(self._store)

          # this releases lock for all other processes,
          # but they should instantly block on the new descriptor
          self.__locked_fh.close()
          self.__locked_fh = fh_new

          if not lock:
              self._release_lock()
  ```

  When `self.__xml__()` raises `ValueError`:
  - `qubes.xml` on disk is preserved (temp file is cleaned up by `replace_file`), so there is no on-disk corruption,
  - If `Qubes.save(lock=False)` acquired the lock at line 1549, `self._release_lock()` at line 1574 is skipped (no `try...finally`),
  - Because the offending property stays in `qubesd` memory and `Qubes.save()` serializes all domains monolithically, **every subsequent management write for every qube** (creating disposables, VM start/stop saves, property/feature/tag/firewall updates, `qubes.NotifyUpdates`, `qubes.FeaturesRequest`) fails with `ValueError`,
  - `qubes/tools/qubesd.py:24-30` (`sighandler`) invokes `app.save()` before closing servers and calling `loop.stop()`, so `SIGTERM`/`SIGINT` aborts inside `sighandler` and leaves `qubesd` running until `SIGKILL`.

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Reachable under default `85-admin-backup-restore.policy` whenever a user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup (the paranoid-mode threat model specifically treats the backup and `@tag:backup-restore-mgmt` disposable as untrusted). Also reachable by any opt-in GUI/management domain granted `admin.vm.property.Set`.
  - Not reachable from a plain default AppVM without paranoid restore or Admin API rights (`qubes.FeaturesRequest` in `qubes/api/misc.py:69` and `qubes-core-qubesdb/daemon/db-cmds.c:38-72` both block `\x0b`/`\x0c`, and `admin.vm.feature.Set` in `admin.py:1552` enforces `[\x20-\x7E]*`).

- **Decisive observation for verification:**
  Through `admin.vm.property.Set+kernelopts` targeting a `@tag:backup-restore-in-progress` VM from `@tag:backup-restore-mgmt` (or unit test calling `QubesAdminAPI._property_set`), submit payload `b"foo\x0bbar"`. Observe: (1) `ValueError: All strings must be XML compatible` raised inside `Qubes.save()` -> `Qubes.__xml__()`, (2) subsequent `app.save()` triggered by an unrelated qube (e.g., creating a DispVM or modifying another VM) continues to fail with the same `ValueError`, and (3) sending `SIGTERM` to `qubesd` raises `ValueError` in `sighandler` (`qubesd.py:26`) without stopping the event loop.

- **Duplicate check:**
  **Partial duplicate of `ADV:11-LOW-dom0-qubesd-startup-and-save-failures`** (`/srv/lanes/qubeswave/history.tsv:153`, `/srv/lanes/qubeswave/ref/tracker/advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md:48-52`).
  - `ADV:11-LOW` already reported the `\x0b`/`\x0c` acceptance in `qubes/__init__.py:438-439` (`property.sanitize` using `string.printable`) breaking `qubesd` saves, and noted the fix was **not sent upstream** — hence **still unfixed in both `r44` and `r43`**.
  - **New security context not covered in `ADV:11-LOW`:** `ADV:11-LOW` treated this as outside the threat model ("need the dom0 user, or a management qube that was deliberately given Admin API rights"), missing that **default `85-admin-backup-restore.policy`** grants `admin.vm.property.Set *` to the untrusted paranoid-mode backup-restore disposable (`@tag:backup-restore-mgmt`), and missing that `Qubes.save()` failing inside `qubesd.py:26` `sighandler` prevents clean `SIGTERM` shutdown of `qubesd`.

- **Presence in `r43`:**
  **Yes.** Identical `Qubes.save()` (`r43/qubes-core-admin/qubes/app.py:1198-1239`), identical `Qubes.__xml__()` (`app.py:1173-1193`), and identical `string.printable` in `property.sanitize()` (`r43/qubes-core-admin/qubes/__init__.py:438-443`). (In `r43`, `kernelopts` triggers it; `r44` additionally adds setter-less `bootmode`.)

- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-core-admin/qubes/app.py:Qubes.save` (top 10):
    - `Firewall.save` (`qubes/firewall.py:517-560`): also serializes properties via `lxml.etree.ElementTree.write`, checked `Comment` (`qubes/firewall.py:247-259`) — uses strict allowlist `ascii_letters + digits + ":;,./-_[] "`, so NOT vulnerable to `\x0b`/`\x0c`.
    - `BackupHeader.save` (`qubes/backup.py:107-116`): writes INI config, not `lxml.etree`.
    - `Qubes._acquire_lock`, `Qubes.load`, `Qubes.create_empty_store`, `QubesVM.save_mem`, `FileVolume.commit`, `property.dontsave`, `QMemmanClient.save_mem`: checked; no XML control-char serialization sibling.
  - `qubesidx.py query --tree r44 "XML serialize ElementTree write property sanitize control characters save qubes.xml"` (top 10):
    - Returned `Qubes.save`, `Qubes.__xml__`, `PropertyHolder.xml_properties`, `BaseVM.__xml__`, `LocalVM.__xml__`, `QubesVM.__xml__`, `Volume.__xml__`, `Pool.__xml__`, `Qubes.xml_labels`, `Firewall.save`. All `PropertyHolder`-derived XML serializers (`Qubes`, `BaseVM`, `QubesVM`) share the same `property.sanitize` -> `xml_properties` -> `lxml.etree` path, whereas `admin.vm.feature.Set` (`[\x20-\x7E]*`), `validate_label_name`, and `Firewall.Comment` use stricter allowlists.

- **Confidence:** `medium` — Exact mechanism verified (`lxml.etree` raises `ValueError` on `\x0b`/`\x0c` while `string.printable` allows both) and default-policy reachability from paranoid backup restore + `SIGTERM` hang verified in source; rated `medium` because paranoid-mode restore is an opt-in user workflow and the underlying `string.printable` bug was previously logged in `ADV:11-LOW` (still unfixed upstream).
