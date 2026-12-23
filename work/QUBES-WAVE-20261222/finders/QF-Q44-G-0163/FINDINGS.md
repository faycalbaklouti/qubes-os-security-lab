# Security Findings: Q44-G-0163

- **Chunk:** `Q44-G-0163` (`r44`, class `G`, 275 lines, 21 functions)
- **File:** `qubes-desktop-linux-common/qubesappmenusext/__init__.py:1-275`
- **Leads:** 5 consolidated security leads (`3 high`, `2 medium`), plus 1 non-security dead-code bug noted in `CHECKLIST.md` and `SUMMARY.md` (`AppmenusExtension.provides_network_setter` at lines 166-172 shadowed by duplicate method name at line 184).

---

## LEAD Q44-G-0163-01 | qubes-desktop-linux-common/qubesappmenusext/__init__.py:107 | Unvalidated menu-remove-pending-for tokens allow remote shell injection and arbitrary directory rmtree on VM start

- **Trust boundary:** Compromised GuiVM (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`) or delegated admin VM (with `admin.vm.feature.Set`, even when `qubes.VMShell` and `admin.vm.Console` are denied) -> managed target VM (AppVM, TemplateVM, VaultVM, StandaloneVM, or GuiVM itself) via dom0 `qubesd`; also `@tag:backup-restore-mgmt` -> restored VM during `--paranoid-mode` backup restore (`85-admin-backup-restore.policy:18`).
- **Call chain:**
  1. Untrusted caller invokes `admin.vm.feature.Set+menu-remove-pending-for` on target VM `V` -> `QubesAdminAPI.vm_feature_set` (`qubes-core-admin/qubes/api/admin.py:1542-1561`) validates payload only as printable ASCII (`\A[\x20-\x7E]*\Z`, line 1552).
  2. `AdminExtension.on_feature_set_or_remove` (`qubes-core-admin/qubes/ext/admin.py:30-35, 81-93`) allows the write because `menu-remove-pending-for` is not in `PROHIBITED_FEATURES`.
  3. On `V`'s next boot, `QubesVM.start` (`qubes-core-admin/qubes/vm/qubesvm.py:1723-1725`) fires `domain-start` -> `AppmenusExtension.on_domain_start` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:243-252`).
  4. `on_domain_start` splits `V.features['menu-remove-pending-for']` on whitespace and passes each unvalidated token `to_remove` to `AppmenusExtension.remove_appmenus(to_remove, guivm=V)` (`qubesappmenusext/__init__.py:86-110`).
  5. **Path A (any regular VM without `supported-rpc.qubes.RemoveAppMenusFor`):** `remove_appmenus` hits the `else:` branch at line 107 -> `V.run_for_stdio("qvm-appmenus --remove --quiet -- " + vm_name)` -> `QubesVM.run` (`qubes-core-admin/qubes/vm/qubesvm.py:2367-2373`) runs `qrexec-client -d V "<user>:qvm-appmenus --remove --quiet -- <vm_name>"` -> `qrexec-agent` (`qubes-core-qrexec/libqrexec/exec.c:699-701`, `agent/qrexec-agent.c:316`) executes `execle(pw->pw_shell, arg0, "-c", cmd, NULL, env)` as `V`'s default user (passwordless `sudo` root in standard Qubes templates).
  6. **Path B (a GuiVM or VM advertising `supported-rpc.qubes.RemoveAppMenusFor`):** `remove_appmenus` hits line 100 -> `V.run_service_for_stdio("qubes.RemoveAppMenusFor+" + vm_name)` -> `qrexec-agent` `find_qrexec_service` (`qubes-core-qrexec/libqrexec/exec.c:394-441, 792-798`) calls `lstat("/etc/qubes-rpc/qubes.RemoveAppMenusFor+<vm_name>")`, receives `ENOENT` (returns `-1`), and falls back to `/etc/qubes-rpc/qubes.RemoveAppMenusFor` while passing `<vm_name>` verbatim as `$1` (`libqrexec/exec.c:157, 210`) -> `/usr/bin/qvm-appmenus --remove --quiet -- "$1"` (`qubes-desktop-linux-common/qubesappmenus/qubes.RemoveAppMenusFor:11`) -> `shutil.rmtree(os.path.join(basedir, str(vm)))` (`qubes-desktop-linux-common/qubesappmenus/__init__.py:853`).
- **Attacker control, vulnerable code, and failure mode:**
  The attacker controls every non-whitespace printable ASCII character in `to_remove` (including shell metacharacters `;`, `|`, `&`, `$()`, backticks, `${IFS}`, `>`, `<` for Path A, and `..` or absolute paths such as `/home/user` for Path B).

  ```python
  # qubes-desktop-linux-common/qubesappmenusext/__init__.py:98-110
        if guivm.klass == 'AdminVM' or guivm.features.check_with_template("supported-rpc.qubes.RemoveAppMenusFor", None):
            try:
                await guivm.run_service_for_stdio("qubes.RemoveAppMenusFor+" + vm_name)
            except subprocess.CalledProcessError as e:
                self.log.error("Failed to remove appmenus for '%s' in '%s': %s",
                    vm_name, guivm.name, sanitize_stderr_for_log(e.stderr))
        else:
            # older desktop-linux-common
            try:
                await guivm.run_for_stdio("qvm-appmenus --remove --quiet -- " + vm_name)
            except subprocess.CalledProcessError as e:
                self.log.error("Failed to remove appmenus for '%s' in '%s': %s",
                    vm_name, guivm.name, sanitize_stderr_for_log(e.stderr))

  # qubes-desktop-linux-common/qubesappmenusext/__init__.py:243-252
    @qubes.ext.handler('domain-start')
    async def on_domain_start(self, vm, event, **kwargs):
        """Process queued menu updates"""
        pending_remove = vm.features.get('menu-remove-pending-for', '').split()
        pending_update = vm.features.get('menu-update-pending-for', '').split()
        if pending_remove:
            vm.log.info("Processing pending menu removals")
            for to_remove in pending_remove:
                await self.remove_appmenus(to_remove, guivm=vm)
            del vm.features['menu-remove-pending-for']
  ```

  What goes wrong:
  - `on_domain_start` runs for every starting VM without checking whether `vm` is actually a GuiVM, and never validates `to_remove` with `qubes.vm.validate_name`.
  - Under Path A, dom0 `qubesd` itself executes arbitrary shell commands inside `V` as `V`'s default user on startup, completely bypassing `qubes.VMShell` and `admin.vm.Console` qrexec policy restrictions.
  - Under Path B, Python's `os.path.join(basedir, '/home/user')` evaluates to `'/home/user'` (and `os.path.join(basedir, '..')` evaluates to `~/.local/share`), causing `qvm-appmenus --remove` to recursively delete arbitrary user-writable directories in `V`.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Under default Qubes OS (`85-admin-backup-restore.policy:18`), `@tag:backup-restore-mgmt` holds `admin.vm.feature.Set *` on `@tag:backup-restore-in-progress` restored VMs (triggering Path A/B when the user later starts the restored VM; note that for a restored AppVM/StandaloneVM the backup already controls its private disk volume, whereas for a restored VM whose private data is audited/skipped or a GuiVM, dom0 still executes injected commands or deletes directories on boot).
  - Under the opt-in GuiVM configuration (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`), the shipped Salt formula grants `admin-local-rwx` (which includes `admin.vm.feature.Set`) over `@tag:guivm-<guivm>` qubes; the same applies to any custom admin-delegated management VM granted `admin.vm.feature.Set` without `qubes.VMShell`/`admin.vm.Console`.
  - Unverified assumption: live execution of `libqrexec/exec.c` `lstat` fallback with `/` in `QUBESRPC` argument from `qrexec-client` was traced from source only (not executed on a live host).
- **Decisive observation for verification:**
  1. For Path A: set `menu-remove-pending-for` on a test AppVM (without `supported-rpc.qubes.RemoveAppMenusFor`) via `admin.vm.feature.Set` to a benign shell-metacharacter marker token (no spaces) and start the AppVM; observe whether the marker side effect (e.g., an empty marker file created in `/tmp`) occurs inside the AppVM during `domain-start` despite `qubes.VMShell` being denied.
  2. For Path B: on a test VM with `supported-rpc.qubes.RemoveAppMenusFor=1`, set `menu-remove-pending-for` to a benign relative path inside a throwaway `XDG_DATA_HOME` test tree (e.g., `../canary_dir`) and invoke `remove_appmenus`; observe whether `canary_dir` outside `qubes-appmenus/` is recursively removed before the fix and rejected with `validate_name` after the fix.
- **Duplicate check:** **New.** Zero hits in `/srv/lanes/qubeswave/history.tsv` for `menu-remove-pending-for` or `RemoveAppMenusFor`. In `/srv/lanes/qubeswave/ref/tracker/work/AUDIT-DLC-81-NEON/FINDINGS.md`, F1 audited `menu-update-pending-for` on unmerged PR #81 and explicitly noted that `pending_remove` constrains `guivm=vm`, missing both the shell injection via `remove_appmenus:107` and the `shutil.rmtree` path traversal via `remove_appmenus:100`.
- **`r43` parity:** **Yes, identically vulnerable** in `/srv/lanes/qubeswave/trees/r43/qubes-desktop-linux-common/qubesappmenusext/__init__.py` at lines `86-110` (`remove_appmenus`, line `107` `run_for_stdio` and line `100` `run_service_for_stdio`) and lines `229-238` (`on_domain_start`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenusext/__init__.py:AppmenusExtension.remove_appmenus:86`: top hits checked were `qubesappmenus/__init__.py:Appmenus.appmenus_remove:485`, `qubesappmenusext/__init__.py:remove_from_disk:151`, `qubesappmenus/qubes.RemoveAppMenusFor:3`, `qubesappmenusext/__init__.py:update_appmenus:59`, `qubesappmenus/__init__.py:_remove_menu_files:511`. Confirmed `qubesappmenus/__init__.py:847-855` (`qvm-appmenus --remove`) also lacks `validate_name` / path-containment checks before `shutil.rmtree(os.path.join(basedir, str(vm)))`, forming the second half of Path B.
  - `qubesidx.py query --tree r44 "run_for_stdio string concatenation unvalidated feature vm name command injection"`: top hits checked were `qubes-core-admin/qubes/vm/qubesvm.py:QubesVM.run_for_stdio:2375`, `qubes-core-admin/qubes-rpc/admin.vm.Console:2`, `qubes-core-admin/qubes/vm/adminvm.py:run_service_for_stdio:391`, `qubes-core-agent-linux/qubes-rpc/qubes.VMExec:3`, `qubes-core-agent-linux/qubes-rpc/qrun-in-vm:20`. A tree-wide grep confirmed `qubesappmenusext/__init__.py:81` and `107` are the **only two non-test callers of `run_for_stdio` across all 14 repositories in `r44`**.
- **Confidence:** **high** — every link from `admin.vm.feature.Set` (`qubes/api/admin.py:1552`) and `PROHIBITED_FEATURES` (`qubes/ext/admin.py:30-35`) through `on_domain_start:246-251`, `remove_appmenus:100,107`, `qubesvm.py:2371`, `libqrexec/exec.c:398,699,795`, `qrexec-agent.c:316`, and `qubesappmenus/__init__.py:853` is directly verified in source with no intervening sanitization.

---

## LEAD Q44-G-0163-02 | qubes-desktop-linux-common/qubesappmenusext/__init__.py:74 | Unbounded GuiVM stdio, missing timeouts, uncaught QubesVMError, and unrestricted guivm self-assignment enable dom0 qubesd OOM-kill and lifecycle hang

- **Trust boundary:**
  1. Compromised `@tag:backup-restore-mgmt` DispVM (untrusted backup archive in `--paranoid-mode`) -> **dom0 (`qubesd`)** and unrelated peer VMs (default Qubes OS policy `85-admin-backup-restore.policy:5,20`, no GuiVM setup required).
  2. Compromised dedicated GuiVM (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`) -> **dom0 (`qubesd`)** and all VMs/DispVMs using that GuiVM.
- **Call chain:**
  - **Path A (Default Qubes OS via paranoid backup restore):**
    1. `@tag:backup-restore-mgmt` creates a restored VM `R` via `admin.vm.Create.AppVM` (`85-admin-backup-restore.policy:5`).
    2. `@tag:backup-restore-mgmt` calls `admin.vm.property.Set+guivm` on `R` (`85-admin-backup-restore.policy:20`) with payload set to its own running DispVM name (neither `qubes-core-admin/qubes/ext/admin.py:37-40` nor `qubes-core-admin/qubes/ext/gui.py:66-73` restricts `guivm` beyond loop detection, and `displays_itself(R, backup_restore_mgmt, dom0)` is `False`).
    3. `AppmenusExtension.provides_network_setter` (`qubesappmenusext/__init__.py:184-193`, `@qubes.ext.handler('property-set:guivm')`) schedules `self.update_appmenus(R)` (`lines 59-84`).
    4. Because `guivm` (the attacker DispVM) is running, dom0 `qubesd` immediately runs `await guivm.run_for_stdio("qvm-appmenus --update --quiet --force -- " + R.name)` (line 81) — or `await guivm.run_service_for_stdio("qubes.UpdateAppMenusFor+" + R.name)` (line 74) if the DispVM first advertised `supported-rpc.qubes.UpdateAppMenusFor=1` via `qubes.FeaturesRequest` (`90-default.policy:25`, `qubes/ext/supported_features.py:76-106`, which does not restrict template-based VMs).
    5. Both `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:2340-2356`) and `QubesVM.run_for_stdio` (`qubesvm.py:2381-2395`) pipe `stdout=PIPE, stderr=PIPE` and await `p.communicate()` with **no byte limit and no timeout**.
    6. (Variant on `admin.vm.property.Set+guivm`: setting `R.guivm` to an unrelated third-party VM such as `vault` causes dom0 `qubesd` to immediately execute `qvm-appmenus` inside `vault` if running, or mutate `vault.features['menu-update-pending-for']` / `'menu-remove-pending-for'` if halted, despite zero permission on `vault`.)
  - **Path B (Dedicated GuiVM -> dom0 `qubesd`):**
    1. Any VM/DispVM creation (`create_on_disk:112-114` via `QubesVM.create_on_disk` / `DispVM.gen_disposable`), removal (`remove_from_disk:151-156` via `QubesVM.remove_from_disk` / `DispVM._delete_domain`), property/feature change (`lines 158-241`), GuiVM boot (`on_domain_start:243-261`), or VM shutdown (`on_domain_shutdown:263-271` -> `collect_pending_tasks:122-129`) invokes `update_appmenus` / `remove_appmenus` or awaits `self.vm_tasks[vm.name]`.
    2. A compromised GuiVM can (i) stream gigabytes to stdout/stderr to OOM-kill `qubesd` in dom0, (ii) hang the RPC indefinitely to wedge `create_on_disk`, `remove_from_disk` (blocking `storage.remove()` and `shutil.rmtree()` in `qubesvm.py:2709-2715`), `on_domain_shutdown` (holding `self._domain_stopped_lock` in `qubesvm.py:1487-1514` and `1946-1981`), and `on_domain_start` (holding `self.startup_lock` in `qubesvm.py:1548-1726`), or (iii) drop qrexec while running so `QubesVM.run_service` (`qubesvm.py:2308-2311`) raises `QubesVMError`, which is **not caught** by `except subprocess.CalledProcessError` (`qubesappmenusext/__init__.py:75, 82, 101, 108`), aborting `create_on_disk` after `storage.create()` (leaking storage because cleanup ended at `qubesvm.py:2688`) and aborting `remove_from_disk` before `storage.remove()` (leaking DispVM/VM storage volumes and directories).
    3. Additionally, `collect_pending_tasks` (`lines 122-129`) runs `del self.vm_tasks[vm.name]` after `await asyncio.gather(*tasks, return_exceptions=True)`, silently dropping any new tasks appended to `self.vm_tasks[vm.name]` during the await.
- **Attacker control, vulnerable code, and failure mode:**
  The untrusted GuiVM (or self-assigned `@tag:backup-restore-mgmt` DispVM) controls stdout/stderr byte volume, response duration, and qrexec connection state.

  ```python
  # qubes-desktop-linux-common/qubesappmenusext/__init__.py:72-84
        if guivm.klass == 'AdminVM' or guivm.features.check_with_template("supported-rpc.qubes.UpdateAppMenusFor", None):
            try:
                await guivm.run_service_for_stdio("qubes.UpdateAppMenusFor+" + vm.name)
            except subprocess.CalledProcessError as e:
                self.log.error("Failed to update appmenus for '%s' in '%s': %s",
                    vm.name, guivm.name, sanitize_stderr_for_log(e.stderr))
        else:
            # older desktop-linux-common
            try:
                await guivm.run_for_stdio("qvm-appmenus --update --quiet --force -- " + vm.name)
            except subprocess.CalledProcessError as e:
                self.log.error("Failed to update appmenus for '%s' in '%s': %s",
                    vm.name, guivm.name, sanitize_stderr_for_log(e.stderr))

  # qubes-desktop-linux-common/qubesappmenusext/__init__.py:112-114, 122-129, 151-156, 184-193, 263-271
    @qubes.ext.handler('domain-create-on-disk')
    async def create_on_disk(self, vm, event):
        await self.update_appmenus(vm)

    async def collect_pending_tasks(self, vm):
        """Wait for any pending tasks to complete"""
        tasks = self.vm_tasks[vm.name]
        if not tasks:
            return
        await asyncio.gather(*tasks, return_exceptions=True)
        with contextlib.suppress(KeyError):
            del self.vm_tasks[vm.name]

    @qubes.ext.handler('domain-remove-from-disk')
    async def remove_from_disk(self, vm, event):
        await self.collect_pending_tasks(vm)
        await self.remove_appmenus(vm.name, vm.guivm)

    @qubes.ext.handler('property-set:guivm')
    def provides_network_setter(self, vm, event, name, newvalue, oldvalue=None):
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        if oldvalue and oldvalue != newvalue:
            self.vm_tasks[vm.name].append(
                asyncio.ensure_future(self.remove_appmenus(vm.name, oldvalue)))
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))
  ```

  What goes wrong: `qubesd` in dom0 buffers unlimited guest output in memory until OOM-killed (taking down Qubes management across all domains), deadlocks lifecycle operations (`create_on_disk`, `remove_from_disk`, `domain-shutdown`, `domain-start`) indefinitely while holding per-domain locks, or aborts VM creation/deletion leaving orphaned storage volumes on disk.
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Path A works under **default Qubes OS** with zero opt-in GUI changes whenever a user runs `qvm-backup-restore --paranoid-mode` on an untrusted backup archive (`85-admin-backup-restore.policy` ships enabled by default).
  - Path B requires an opt-in dedicated GuiVM (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`) where the GuiVM is compromised and dom0 must remain isolated from it.
  - Note: `QubesVM.run_service` (`qubesvm.py:2318`) calls `qrexec-client`, which streams stdout/stderr without an intrinsic byte cap; exact dom0 OOM threshold depends on dom0 RAM (commonly 4 GiB) and `qubesd` memory cgroup/OOM score.
- **Decisive observation for verification:**
  1. Verify that calling `update_appmenus` / `remove_appmenus` against a non-dom0 `guivm` whose `qubes.UpdateAppMenusFor` handler writes a large bounded test stream (e.g., 64 MiB) causes `qubesd`'s resident memory to grow proportionally with the full stream (and never returns if the handler sleeps without closing stdout/stderr), whereas setting `stdout=subprocess.DEVNULL`, capping `stderr` read size (e.g. 4096 bytes), wrapping in `asyncio.wait_for(..., timeout=...)`, and catching `qubes.exc.QubesVMError` bounds memory, prevents hangs, and lets `create_on_disk` / `remove_from_disk` complete cleanly.
  2. Verify that under `85-admin-backup-restore.policy`, `admin.vm.property.Set+guivm` from `@tag:backup-restore-mgmt` on a `@tag:backup-restore-in-progress` VM is currently accepted for `newvalue=<self>` and triggers `update_appmenus` against the running restore DispVM.
- **Duplicate check:** **New.** Zero hits in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubesd` OOM via `update_appmenus`/`remove_appmenus` `run_service_for_stdio`/`run_for_stdio`, uncaught `QubesVMError` volume leaks in `create_on_disk`/`remove_from_disk`, or `@tag:backup-restore-mgmt` `guivm` self-assignment.
- **`r43` parity:** **Yes, identically vulnerable** in `/srv/lanes/qubeswave/trees/r43/qubes-desktop-linux-common/qubesappmenusext/__init__.py` at lines `59-114`, `122-129`, `151-156`, `174-183`, and `249-257`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenusext/__init__.py:AppmenusExtension.update_appmenus:59`: checked `qubesappmenus/__init__.py:appmenus_update:718`, `qubesappmenus/qubes.UpdateAppMenusFor:3`, `qubesappmenusext/__init__.py:remove_appmenus:86`.
  - `qubesidx.py query --tree r44 "run_service_for_stdio run_for_stdio untrusted VM no timeout unbounded stdout stderr"`: checked `qubes-core-admin/qubes/vm/qubesvm.py:run_service_for_stdio:2327` and `run_for_stdio:2375` (root helper methods lack output-cap and timeout parameters), plus sibling `qubesd` extension callers across `r44`:
    - **Contrast (safe patterns):** `qubes-core-admin/qubes/ext/audio.py:109-115` passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`; `qubes-core-admin/qubes/vm/mix/net.py:390-395` wraps `run_service_for_stdio` in `asyncio.wait_for(..., timeout=10)`.
    - **Sibling cross-repo variants sharing unbounded `run_service_for_stdio` without stdout/stderr cap or timeout:** `qubes-gui-daemon/qubesguidaemon/mic.py:148,183` (AudioVM -> dom0), `qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714,752` (USBVM/guest -> dom0), `qubes-core-admin/qubes/ext/pci.py:516` (guest -> dom0), and `qubes-core-admin/qubes/storage/__init__.py:714` (guest -> dom0).
- **Confidence:** **high** — `QubesVM.run_service_for_stdio` (`qubesvm.py:2349`) and `run_for_stdio` (`qubesvm.py:2388`) demonstrably call `await p.communicate()` without limits or timeout, `update_appmenus`/`remove_appmenus` catch only `CalledProcessError`, and `85-admin-backup-restore.policy:20` + `qubes/ext/admin.py` + `qubes/ext/gui.py` directly allow `@tag:backup-restore-mgmt` to set `guivm` to itself.

---

## LEAD Q44-G-0163-03 | qubes-desktop-linux-common/qubesappmenusext/__init__.py:260 | Unvalidated menu-update-pending-for enables persistent VM boot-kill DoS via dom0 AttributeError and unauthorized cross-VM menu updates

- **Trust boundary:** Compromised GuiVM (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc` with `admin-local-rwx`) -> **dom0**, other GuiVMs (`GuiVM-A -> GuiVM-B`), and managed VMs; also `@tag:backup-restore-mgmt` -> **dom0** and unrelated VMs (under default `85-admin-backup-restore.policy:18`) when a restored VM is started.
- **Call chain:**
  1. Caller invokes `admin.vm.feature.Set+menu-update-pending-for` on VM `V` (`qubes-core-admin/qubes/api/admin.py:1542-1561`). `menu-update-pending-for` is not in `PROHIBITED_FEATURES` (`qubes/ext/admin.py:30-35`), so any ASCII list of space-separated tokens up to 64 KiB (`qubes/api/__init__.py:383`) is accepted.
  2. When `V` starts, `QubesVM.start` (`qubes-core-admin/qubes/vm/qubesvm.py:1723-1738`) fires `domain-start` -> `AppmenusExtension.on_domain_start` (`qubesappmenusext/__init__.py:243-261`).
  3. Lines 253-261 iterate `pending_update` without deduplication, without checking `vm.app.domains[to_update].guivm == vm`, and without excluding `AdminVM` (`dom0`) or `RemoteVM`:
     - If `to_update == 'dom0'`, `'dom0' in vm.app.domains` is `True`, so `update_appmenus(vm.app.domains['dom0'])` executes `guivm = vm.guivm` (`qubesappmenusext/__init__.py:60`) on `AdminVM` (`qubes/vm/adminvm.py` has no `guivm` attribute) -> raises `AttributeError`. `QubesVM.start` (`qubesvm.py:1727-1738`) catches `Exception`, fires `domain-start-failed`, and kills `V` before line 261 (`del vm.features['menu-update-pending-for']`) runs — leaving `V` permanently unbootable until manual feature cleanup.
     - If `to_update` names any other domain `T` on the host (e.g., `vault`, even repeated thousands of times), `update_appmenus(T)` invokes `qvm-appmenus --update` in `T.guivm` (such as **dom0** or another GuiVM `sys-gui-b`, or mutates `sys-gui-b.features['menu-update-pending-for']` if `sys-gui-b` is stopped), crossing the GuiVM isolation boundary and holding `V.startup_lock` for the entire serial loop.
     - After the loop, `del vm.features['menu-update-pending-for']` (line 261) blindly deletes any new pending entries queued while `on_domain_start` was awaiting.
- **Attacker control, vulnerable code, and failure mode:**
  The attacker controls the full whitespace-separated list of domain names (including `'dom0'` and arbitrary repeated unrelated domain names) in `V.features['menu-update-pending-for']`.

  ```python
  # qubes-desktop-linux-common/qubesappmenusext/__init__.py:59-61
    async def update_appmenus(self, vm):
        guivm = vm.guivm

  # qubes-desktop-linux-common/qubesappmenusext/__init__.py:247, 253-261
        pending_update = vm.features.get('menu-update-pending-for', '').split()
        ...
        if pending_update:
            vm.log.info("Processing pending menu updates")
            for to_update in pending_update:
                if to_update not in vm.app.domains:
                    # removed in the meantime, and should be handled
                    # by the loop above
                    continue
                await self.update_appmenus(vm.app.domains[to_update])
            del vm.features['menu-update-pending-for']
  ```

- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Triggerable under default Qubes OS by `@tag:backup-restore-mgmt` on restored VMs (`85-admin-backup-restore.policy:18`, taking effect when the user starts the restored VM), or under an opt-in GuiVM (`sys-gui` with `admin-local-rwx`) on itself or any `@tag:guivm-sys-gui` VM.
  - No unverified assumptions: `AdminVM` has no `guivm` attribute (`qubes/vm/adminvm.py`), `QubesVM.start` kills the VM on any exception from `domain-start` (`qubesvm.py:1727-1738`), and `PROHIBITED_FEATURES` omits `menu-update-pending-for`.
- **Decisive observation for verification:**
  1. Set `menu-update-pending-for` to `dom0` on a test VM and start it (or run `on_domain_start`): observe `AttributeError: 'AdminVM' object has no attribute 'guivm'`, startup abort/kill, and `menu-update-pending-for` remaining set afterward.
  2. Set `menu-update-pending-for` on VM `A` (e.g., `sys-gui-a`) to the name of an unrelated VM `B` whose `guivm` is `dom0` or stopped `sys-gui-b`, then start `A`: observe `update_appmenus(B)` running in `dom0` or appending `B` to `sys-gui-b.features['menu-update-pending-for']`.
- **Duplicate check:** **Previously identified internally in `ref/tracker`, not yet in `history.tsv` / not fixed upstream.** Matches finding **F1** in `/srv/lanes/qubeswave/ref/tracker/work/AUDIT-DLC-81-NEON/FINDINGS.md` (22 Dec 2026 audit of unmerged PR `QubesOS/qubes-desktop-linux-common#81`). Still unfixed in stock `r44` and `r43` and absent from `/srv/lanes/qubeswave/history.tsv`.
- **`r43` parity:** **Yes, identically vulnerable** in `/srv/lanes/qubeswave/trees/r43/qubes-desktop-linux-common/qubesappmenusext/__init__.py` at lines `59-61` and `233, 239-247`.
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenusext/__init__.py:AppmenusExtension.on_domain_start:243`: checked `remove_from_disk:151`, `on_feature_set_menu_items:216`, `on_feature_set_internal:233`, `update_appmenus:59`, `remove_appmenus:86`.
  - `qubesidx.py query --tree r44 "domain-start pending feature lookup app.domains dom0 guivm AttributeError"`: checked `qubes-core-admin/qubes/ext/gui.py:on_domain_init_load:170`, `GUI.on_domain_start:220`, `GUI.on_domain_load_guivm_loop_check:95`, `GUI.set_guivm_on_created_by:210` (all safely use `getattr(..., "guivm", None)` or `hasattr(vm, "guivm")` and filter via `self.attached_vms(vm)` — unlike `AppmenusExtension.on_domain_start` and `update_appmenus`).
- **Confidence:** **high** — direct static proof in `qubesappmenusext/__init__.py:60,253-261`, `qubes/vm/adminvm.py`, `qubes/vm/qubesvm.py:1723-1738`, and `qubes/ext/admin.py:30-35` (and already confirmed by unit tests in `AUDIT-DLC-81-NEON`).

---

## LEAD Q44-G-0163-04 | qubes-desktop-linux-common/qubesappmenusext/__init__.py:275 | on_template_postinstall bypasses vm.guivm isolation and qubes.SyncAppMenus policy to parse untrusted VM appmenus/icons in dom0 without timeout

- **Trust boundary:** Untrusted TemplateVM or StandaloneVM -> **dom0** (even when `vm.guivm` is set to `sys-gui` or `None` and/or `qubes.SyncAppMenus` to `dom0` is denied in qrexec policy).
- **Call chain:**
  1. Untrusted TemplateVM or StandaloneVM (any VM without `hasattr(vm, "template")` whose `qrexec` feature is not yet set in `vm.features`) writes `/features-request/qrexec = 1` in its `untrusted_qdb` and calls `qubes.FeaturesRequest` (`qubes-core-admin/qubes-rpc-policy/90-default.policy:25: allow @anyvm dom0`).
  2. `QubesMiscAPI.qubes_features_request` (`qubes-core-admin/qubes/api/misc.py:42-80`) fires `await self.src.fire_event_async("features-request", ...)` -> `CoreFeatures.qubes_features_request` (`qubes-core-admin/qubes/ext/core_features.py:220-235`).
  3. Because `not qrexec_before and vm.features.get("qrexec", False)` holds, `core_features.py:235` fires `await vm.fire_event_async("template-postinstall")`.
  4. `AppmenusExtension.on_template_postinstall` (`qubesappmenusext/__init__.py:273-275`) calls `await self.run_as_user(['qvm-sync-appmenus', vm.name])` (`lines 37-57`).
  5. `run_as_user` unconditionally spawns `runuser -u <dom0_user> -- env DISPLAY=:0 qvm-sync-appmenus <vm.name>` **in dom0** and awaits `proc.wait()` with **no timeout**.
  6. `qvm-sync-appmenus` (`qubes-desktop-linux-common/qubesappmenus/receive.py:392-422`) sees `QREXEC_REMOTE_DOMAIN` is unset, so it executes `vm.run_service('qubes.GetAppmenus')` (`receive.py:140`, reading lines with no timeout) and `qubesimgconverter.Image.get_xdg_icon_from_vm(vm, ...)` (`receive.py:339-340`, invoking `qubes.GetImageRGBA` and decoding/saving PNGs with Pillow) directly inside **dom0**, then writes `.desktop` templates and runs `appmenus_update(vm)` in **dom0**.
- **Attacker control, vulnerable code, and failure mode:**
  The untrusted StandaloneVM/TemplateVM triggers `template-postinstall` via `qubes.FeaturesRequest` and controls the `qubes.GetAppmenus` and `qubes.GetImageRGBA` responses and timing.

  ```python
  # qubes-desktop-linux-common/qubesappmenusext/__init__.py:37-57
    async def run_as_user(self, command):
        try:
            qubes_group = grp.getgrnam('qubes')
            user = qubes_group.gr_mem[0]
        except KeyError as e:
            self.log.warning('Default user not found: ' + str(e))
            return

        proc = await asyncio.create_subprocess_exec(
            'runuser', '-u', user, '--', 'env', 'DISPLAY=:0',
            *command)
        await proc.wait()
        if proc.returncode != 0:
            self.log.warning('Command \'%s\' failed', ' '.join(command))

  # qubes-desktop-linux-common/qubesappmenusext/__init__.py:273-275
    @qubes.ext.handler('template-postinstall')
    async def on_template_postinstall(self, vm, event):
        await self.run_as_user(['qvm-sync-appmenus', vm.name])
  ```

  What goes wrong:
  - **GuiVM / headless isolation & qrexec policy bypass:** Even if an administrator sets `vm.guivm = sys-gui` or `vm.guivm = None` (e.g., an untrusted HVM/StandaloneVM isolated from dom0's desktop/appmenu stack) and denies `qubes.SyncAppMenus` to `dom0` in qrexec policy, `on_template_postinstall` ignores `vm.guivm` completely and forces dom0 to connect to the guest's `qubes.GetAppmenus` and `qubes.GetImageRGBA`, parsing untrusted desktop metadata and icons in dom0 and creating dom0 menu entries.
  - **Indefinite hang of `qubes.FeaturesRequest` & dom0 process leak:** Neither `run_as_user:55` (`await proc.wait()`) nor `receive.py:142` (`p.stdout.readline`) enforces a timeout, so a guest that stalls `qubes.GetAppmenus` holds the `runuser` + `qvm-sync-appmenus` process in dom0 and stalls `qubes.FeaturesRequest` before `self.app.save()` (`qubes/api/misc.py:80`) until the VM is shut down.
  - (Minor robustness note: `run_as_user:47` does not catch `IndexError` when `qubes` group has empty `gr_mem`, unlike `qubes/vm/adminvm.py:368`.)
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Fires once per TemplateVM/StandaloneVM on the first `qubes.FeaturesRequest` (or `qubes.NotifyTools`) where `qrexec` is not yet in `vm.features` (e.g., freshly created StandaloneVMs/HVMs or newly installed templates; template-based AppVMs are blocked at `core_features.py:35`).
  - On default dom0-GUI systems where `guivm=dom0`, `90-default.policy:64` already allows `qubes.SyncAppMenus` to `dom0`; the GuiVM/policy bypass applies when `vm.guivm` is `sys-gui` or `None` or when `qubes.SyncAppMenus` to `dom0` is denied, while the indefinite `FeaturesRequest` hang applies on default systems too.
- **Decisive observation for verification:**
  1. Create a test StandaloneVM with `guivm=None` (or `guivm=sys-gui`) and `qrexec` unset in `vm.features`, and deny `qubes.SyncAppMenus` to `dom0`; have the VM invoke `qubes.FeaturesRequest` with `qrexec=1`. Observe dom0 executing `runuser ... qvm-sync-appmenus <vm>` and pulling `qubes.GetAppmenus` into dom0 despite `guivm=None` and the deny policy.
  2. Have `qubes.GetAppmenus` sleep without closing stdout during that call; observe `qubes.FeaturesRequest` and the dom0 `qvm-sync-appmenus` process remaining hung indefinitely without timing out.
- **Duplicate check:** **New.** Zero hits in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/` for `on_template_postinstall` bypassing `vm.guivm` / `qubes.SyncAppMenus` policy or hanging `run_as_user`.
- **`r43` parity:** **Yes, identically vulnerable** in `/srv/lanes/qubeswave/trees/r43/qubes-desktop-linux-common/qubesappmenusext/__init__.py` at lines `37-57` (`run_as_user`) and lines `259-261` (`on_template_postinstall`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenusext/__init__.py:AppmenusExtension.on_template_postinstall:273`: checked `update_appmenus:59`, `receive.py:process_appmenus_templates:285`, `template_for_dispvms_setter:174`, `receive.py:main:392`, `qubesappmenus/__init__.py:appmenus_init:595`.
  - `qubesidx.py query --tree r44 "template-postinstall runuser run_as_user sync appmenus ignoring guivm"`: checked `qubesappmenus/qubes.SyncAppMenus:2`, `qubes-core-agent-linux/qubes-rpc/post-install.d/10-qubes-core-agent-appmenus.sh:3`, `qubes-core-agent-linux/app-menu/qubes-trigger-sync-appmenus.sh:5`. Also checked sibling `clone_disk_files` (`qubesappmenusext/__init__.py:116-120`), which likewise invokes `run_as_user(['qvm-appmenus', ...])` directly in dom0 while ignoring `vm.guivm` (dom0-initiated only, so not guest-triggered).
- **Confidence:** **medium** — the `vm.guivm` and `qubes.SyncAppMenus` policy bypass and missing timeout are exact in source, rated `medium` because the isolation-boundary bypass requires `vm.guivm != dom0` (dedicated GuiVM or `guivm=None`) or a restricted `SyncAppMenus` policy and only triggers on first `qrexec=1` advertisement of a TemplateVM/StandaloneVM.

---

## LEAD Q44-G-0163-05 | qubes-desktop-linux-common/qubesappmenusext/__init__.py:163 | Unbounded concurrent asyncio task and dom0 subprocess spawning across property and feature setters enables dom0 process/RAM exhaustion

- **Trust boundary:** Compromised `@tag:backup-restore-mgmt` DispVM (default Qubes OS policy `85-admin-backup-restore.policy:18,20`) or compromised GuiVM (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc` under `admin-local-rwx`) -> **dom0 (`qubesd` and dom0 user process/RAM/PID space)**.
- **Call chain:**
  1. Untrusted caller rapidly invokes any of:
     - `admin.vm.property.Set+label` -> `label_setter` (`qubesappmenusext/__init__.py:158-164`)
     - `admin.vm.property.Set+template_for_dispvms` -> `template_for_dispvms_setter` (`lines 174-182`, when `appmenus-dispvm` is set)
     - `admin.vm.property.Set+guivm` -> `provides_network_setter` (`lines 184-193`)
     - `admin.vm.feature.Set+appmenus-dispvm` / `Remove+appmenus-dispvm` -> `on_feature_set_appmenus_dispvm` / `on_feature_del_appmenus_dispvm` (`lines 195-214`)
     - `admin.vm.feature.Set+menu-items` -> `on_feature_set_menu_items` (`lines 216-223`)
     - `admin.vm.feature.Set+internal` / `Remove+internal` -> `on_feature_set_internal` / `on_feature_del_internal` (`lines 225-241`)
  2. Both `Property.__set__` (`qubes-core-admin/qubes/__init__.py:269-281`) and `Features.__setitem__` (`qubes-core-admin/qubes/features.py:84-95`) fire `property-set:*` / `domain-feature-set:*` unconditionally even when `newvalue == oldvalue`.
  3. Every one of the 8 active handlers immediately appends a brand-new `asyncio.ensure_future(self.update_appmenus(vm))` (or `remove_appmenus`) to `self.vm_tasks[vm.name]` with **no `value == oldvalue` guard, no coalescing/deduplication, and no per-VM or global concurrency limit**, and the Admin API call returns immediately while the background coroutine spawns `runuser -u <user> -- qrexec-rpc-multiplexer qubes.UpdateAppMenusFor+<vm>` -> `/usr/bin/qvm-appmenus --update --force --quiet -- <vm>` -> `xdg-desktop-menu` in **dom0** (when `vm.guivm == dom0`) or concurrent `qrexec-client` subprocesses + pipes in **dom0** (when `vm.guivm` is a GuiVM).
- **Attacker control, vulnerable code, and failure mode:**
  The attacker controls the call rate of `admin.vm.feature.Set` / `admin.vm.property.Set` on its permitted target VM(s).

  ```python
  # qubes-desktop-linux-common/qubesappmenusext/__init__.py:158-164 (representative of 8 handlers, lines 158-241)
    @qubes.ext.handler('property-set:label')
    def label_setter(self, vm, event, **kwargs):
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))
  ```

  What goes wrong: Because each Admin API call completes in milliseconds (`qubes.xml` save) while each spawned dom0 `runuser` -> `qvm-appmenus --update --force` -> `xdg-desktop-menu` pipeline takes hundreds of milliseconds to seconds (and allocates Python + Pillow + subprocess memory and pipe FDs), repeated calls pile up unbounded concurrent tasks in `self.vm_tasks[vm.name]` and concurrent heavy subprocesses in dom0, exhausting dom0 RAM, CPU, FDs, or PIDs (and also creating concurrent write races on `apps/`, `apps.icons/`, and `xdg-desktop-menu` files in dom0).
- **Preconditions under Qubes OS defaults & unverified assumptions:**
  - Reachable under default Qubes OS by `@tag:backup-restore-mgmt` during `--paranoid-mode` backup restore (`85-admin-backup-restore.policy:18,20`) on a restored VM whose `guivm` is `dom0`, and under opt-in GuiVM (`sys-gui` with `admin-local-rwx`).
  - Unverified assumption: exact concurrency amplification ratio in dom0 depends on `self.app.save()` latency vs `qvm-appmenus --update --force` runtime on target hardware (multiple concurrent Admin API calls can also be pipelined in parallel over separate qrexec connections, since `vm_feature_set` / `vm_property_set` hold no cross-call serialization lock).
- **Decisive observation for verification:**
  Send a short burst (e.g., 20 repeated identical `admin.vm.feature.Set+menu-items` or `admin.vm.property.Set+label` calls) on a test VM and inspect `len(ext.vm_tasks[vm.name])` and active `qvm-appmenus` subprocesses in dom0: observe N concurrent tasks and subprocesses spawned simultaneously instead of coalescing to at most one active update plus one pending rerun (and zero updates on no-op `value == oldvalue` writes).
- **Duplicate check:** **Mostly new.** Zero hits in `/srv/lanes/qubeswave/history.tsv`. In `/srv/lanes/qubeswave/ref/tracker/work/AUDIT-DLC-81-NEON/FINDINGS.md`, F1 briefly mentioned unbounded `self.vm_tasks[vm.name].append(...)` specifically for unmerged PR #81's new `on_feature_set_menu_update_pending` handler; the same unbounded spawning across all 8 existing `r44`/`r43` handlers (`lines 158-241`) has not been reported.
- **`r43` parity:** **Yes, vulnerable** in `/srv/lanes/qubeswave/trees/r43/qubes-desktop-linux-common/qubesappmenusext/__init__.py` across all active handlers (`label_setter:158-164`, `provides_network_setter:174-183`, `on_feature_del_appmenus_dispvm:185-191`, `on_feature_set_appmenus_dispvm` (`menu-items`):202-209, `on_feature_del_internal:211-217`, `on_feature_set_internal:219-227`).
- **Cross-repo variant check:**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenusext/__init__.py:AppmenusExtension.on_feature_set_menu_items:216`: all 7 sibling handlers in `qubesappmenusext/__init__.py` (`lines 158-241`) share the exact same pattern.
  - `qubesidx.py query --tree r44 "ensure_future append tasks property-set feature-set unbounded subprocesses"`: checked `qubes-core-admin/qubes/vm/adminvm.py:on_feature_set_preload_dispvm_max:511-533` and `qubes-core-admin/qubes/ext/audio.py:on_property_set:120-141` — both explicitly guard with `if value == oldvalue: return` / `if newvalue == oldvalue: return`, unlike `AppmenusExtension`.
- **Confidence:** **medium** — the missing `value == oldvalue` checks and unbounded concurrent `ensure_future` subprocess spawning are directly verified in source; rated `medium` because real-world dom0 OOM/exhaustion severity depends on `app.save()` vs `qvm-appmenus` timing on live dom0 and requires either paranoid backup restore or a compromised GuiVM.
