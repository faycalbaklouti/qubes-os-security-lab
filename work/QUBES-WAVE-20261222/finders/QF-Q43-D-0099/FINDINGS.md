# Findings: Q43-D-0099

Target chunk: `r43` / `qubes-desktop-linux-common/qubesappmenusext/__init__.py:1-261` (20 functions).

## LEAD Q43-D-0099-01 | qubes-desktop-linux-common/qubesappmenusext/__init__.py:107 | Unvalidated menu-remove-pending-for feature causes dom0-initiated shell command injection or arbitrary directory deletion on domain-start

### Trust boundary and call chain
- **Trust boundary**: `delegated-admin / GuiVM (caller with admin.vm.feature.Set without qubes.VMShell/VMExec) -> target managed qube` (and `backup-restore-mgmt -> dom0/restored qube` via `menu-update-pending-for` and `menu-remove-pending-for`).
- **Call chain**:
  1. Attacker calls `admin.vm.feature.Set+menu-remove-pending-for` on a target qube `T`: `qubes-core-admin/qubes/api/admin.py:1176-1193` (`QubesAdminAPI.vm_feature_set`) allows any printable ASCII payload (`\A[\x20-\x7E]*\Z` at `:1184`).
  2. `qubes-core-admin/qubes/ext/admin.py:30-35,62-74` (`PROHIBITED_FEATURES` / `AdminExtension.on_feature_set_or_remove`) does **not** prohibit `menu-remove-pending-for` or `menu-update-pending-for`, and no `domain-feature-pre-set:*` handler validates them.
  3. On the next start of `T`, `QubesVM.start()` fires `domain-start` (`qubes-core-admin/qubes/vm/qubesvm.py:1578-1580`).
  4. `AppmenusExtension.on_domain_start()` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:229-247`) splits `vm.features.get('menu-remove-pending-for', '')` on whitespace without verifying `vm` is a GuiVM or validating tokens, and calls `await self.remove_appmenus(to_remove, guivm=vm)` (`:237`).
  5. `AppmenusExtension.remove_appmenus()` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:86-110`):
     - **Path A (all normal AppVMs, TemplateVMs, StandaloneVMs, and older GuiVMs lacking `supported-rpc.qubes.RemoveAppMenusFor`)**: line `:107` calls `await guivm.run_for_stdio("qvm-appmenus --remove --quiet -- " + vm_name)`, which passes `"{}:{}".format(user, command)` to `qrexec-client -d <vm.name>` (`qubes-core-admin/qubes/vm/qubesvm.py:1943-1958`), executing the concatenated string through a shell inside `T` as `T`'s default user.
     - **Path B (qubes advertising `supported-rpc.qubes.RemoveAppMenusFor`, e.g., GuiVMs)**: line `:100` calls `await guivm.run_service_for_stdio("qubes.RemoveAppMenusFor+" + vm_name)`, bypassing qrexec policy argument validation. Inside `T`, `libqrexec/exec.c:356-447,792-798` (`find_qrexec_service` / `find_file`) gets `ENOENT` from `lstat` on `qubes.RemoveAppMenusFor+<vm_name>`, falls back to the base service `/etc/qubes-rpc/qubes.RemoveAppMenusFor`, and passes `<vm_name>` verbatim as `$1` (`libqrexec/exec.c:154-160,204`). `qubes.RemoveAppMenusFor:11,14` passes `"$1"` to `qvm-appmenus --remove --quiet -- "$1"`, where `qubes-desktop-linux-common/qubesappmenus/__init__.py:819-827` runs `shutil.rmtree(os.path.join(basedir, str(vm)))` (`:825`).
  6. **Secondary startup-crash path (`menu-update-pending-for`)**: `on_domain_start()` (`:240-247`) accepts `to_update = "dom0"` because `"dom0" in vm.app.domains` is true, then calls `update_appmenus(vm.app.domains["dom0"])` (`:246`), which accesses `vm.guivm` (`:60`) on `AdminVM` (which lacks a `guivm` attribute), raising unhandled `AttributeError`, aborting `QubesVM.start()` via `domain-start-failed` (`qubes/vm/qubesvm.py:1582-1598`), and leaving `menu-update-pending-for` undeleted.

### Attacker control, vulnerable code, and impact
- Attacker controls the full printable ASCII string values of `vm.features['menu-remove-pending-for']` and `vm.features['menu-update-pending-for']` on any qube `T` where policy allows `admin.vm.feature.Set`.
- Vulnerable code (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:98-110` and `:229-247`):
```python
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
```
```python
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
- **What goes wrong**:
  - In Path A, dom0 itself executes attacker-controlled shell commands inside `T` as `T`'s default user upon `domain-start`, completely bypassing `qubes.VMShell` / `qubes.VMExec` deny policies (`90-default.policy:102-136`). Because `.split()` splits on whitespace, any single non-whitespace shell token containing metacharacters (`;`, `|`, `$()`, `${IFS}`, redirections) is interpreted directly by `/bin/sh` inside `T`.
  - In Path B, tokens such as `..` or an absolute path like `/home/user` resolve via `os.path.join(basedir, str(vm))` outside `basedir`, causing `shutil.rmtree` to recursively delete `~/.local/share` or any user-owned directory in `T`.
  - In the `menu-update-pending-for` loop, listing `dom0` prevents `T` from booting at all until dom0 deletes the feature; listing other VMs triggers `update_appmenus` in those VMs' GUI domains (e.g., `dom0`) without verifying `vm.app.domains[to_update].guivm == vm`.

### Preconditions and unverified assumptions
- Under default Qubes OS 4.3 policy, unprivileged AppVMs cannot call `admin.vm.feature.Set` and `qubes.FeaturesRequest` cannot set `menu-remove-pending-for` or `menu-update-pending-for`.
- Exploiting Path A/B across a privilege boundary requires a caller that holds `admin.vm.feature.Set` on target qube `T` without arbitrary command execution rights (`qubes.VMShell` / `qubes.VMExec`) on `T`:
  1. Opt-in `sys-gui` / `sys-gui-gpu` or any delegated management qube configured via `include/admin-local-rwx` (which grants `admin.vm.feature.Set` over `@tag:guivm-sys-gui` or managed VMs while `qubes.VMShell`/`qubes.VMExec` remain denied). Exact `50-gui-sys-gui.policy` rules for `qubes.VMShell`/`qubes.VMExec` were not directly read from a Salt package tree because `qubes-mgmt-salt-dom0-virtual-machines` is not in `/srv/lanes/qubeswave/trees/r43`; however `admin-local-rwx` is explicitly designed to grant local Admin API calls without `qubes.VMShell` (`90-default.policy:81-136`).
  2. Default-shipped `85-admin-backup-restore.policy:15` during opt-in `--paranoid-mode` backup restore (`@tag:backup-restore-mgmt -> @tag:backup-restore-in-progress`), though `backup-restore-mgmt` also has `admin.vm.volume.Import` on restored qubes (so shell execution on the restored qube is not an escalation over volume import alone, while `menu-update-pending-for` can still reference `dom0` or unrelated domains).

### Decisive verification observation
- For Path A: on a target AppVM `T` lacking `supported-rpc.qubes.RemoveAppMenusFor` and with `qubes.VMShell`/`qubes.VMExec` denied from a management qube `M` that only has `admin.vm.feature.Set` on `T`, setting `menu-remove-pending-for` on `T` to a harmless marker command (whitespace-free) and starting `T` should fail/be rejected with a fix, whereas on unpatched code `qubesd` invokes `qrexec-client -d T` with the shell string and the marker file is created inside `T` during `domain-start`.
- For Path B: on a qube `G` advertising `supported-rpc.qubes.RemoveAppMenusFor`, setting `menu-remove-pending-for` to `..` (or a throwaway path under `/tmp`) and starting `G` should be rejected by `validate_name` / `PROHIBITED_FEATURES` with a fix, whereas on unpatched code `qubes.RemoveAppMenusFor` invokes `qvm-appmenus --remove --quiet -- <arg>` and `shutil.rmtree` removes the resolved directory outside `basedir`.
- For the `menu-update-pending-for` crash: setting `menu-update-pending-for` to `dom0` and starting `T` raises `AttributeError` in `qubesd` and causes `T.start()` to fail with `domain-start-failed`, leaving `menu-update-pending-for` set.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QubesOS/qubes-issues#11324` / PR `qubes-desktop-linux-common#84` (`ADV:21-LOW-dom0-appicons-path-traversal`) covers `/` traversal in `menu-items` inside `qubesappmenus/__init__.py:appicons_create()`.
  - `QubesOS/qubes-issues#11358` / PR `#1032` / PR `#543` cover `backup-restore-mgmt` tag retention.
  - `AUDIT:entry-points-2026-12-17` explicitly listed `qubesappmenusext` as reviewed with no issues and missed this bug.
- **Status: new.**

### Status in r44
- **Present identically in `r44`**: `r44/qubes-desktop-linux-common/qubesappmenusext/__init__.py` has the exact same `remove_appmenus` and `on_domain_start` code, and `r44/qubes-core-admin/qubes/ext/admin.py:30-35` still omits `menu-remove-pending-for` and `menu-update-pending-for` from `PROHIBITED_FEATURES`.

### Cross-repo variant check
- `qubesidx.py similar r43:qubes-desktop-linux-common/qubesappmenusext/__init__.py:AppmenusExtension.remove_appmenus` and `...on_domain_start`: top hits are the sibling methods in `qubesappmenusext/__init__.py` (`update_appmenus`, `remove_from_disk`, `on_feature_*`) and `qubesappmenus/__init__.py` (`appmenus_remove`, `appicons_remove`, `main`). Checked `update_appmenus:81` (`run_for_stdio("qvm-appmenus --update --quiet --force -- " + vm.name)`): safe from shell injection because `vm` is resolved via `vm.app.domains[to_update]` and `vm.name` is validated by `validate_name`, though `vm.app.domains["dom0"]` lacks `.guivm`. Checked `qubesappmenus/__init__.py:819-827`: `main` passes `args.domains` straight into `appmenus_remove(vm)`, `appicons_remove(vm)`, and `shutil.rmtree(os.path.join(basedir, str(vm)))` without validating `vm` as a VM name (the downstream sink of Path B).
- `qubesidx.py query --tree r43 'run_for_stdio shell command feature string concatenation'` plus direct grep of `run_for_stdio` across all of `r43`: `qubesappmenusext/__init__.py:81` and `:107` are the **only** two production callers of `QubesVM.run_for_stdio` in `qubes-core-admin` and `qubes-desktop-linux-common`. Checked other hits (`qubes/storage/zfs.py:_generate_zfs_command`, `qubes/utils.py:cryptsetup`, `qubes/backup.py:launch_proc_with_pty`): none concatenate feature values into shell commands.

### Confidence
- **high** — Every step from `admin.vm.feature.Set` (`qubes/api/admin.py:1184`) past `PROHIBITED_FEATURES` (`qubes/ext/admin.py:30-35`) through `on_domain_start` (`:232-237`), `remove_appmenus` (`:100,:107`), `QubesVM.run` (`qubes/vm/qubesvm.py:1943-1958`), `libqrexec/exec.c:356-447,792-798`, and `qubesappmenus/__init__.py:825` is directly verified in source.

---

## LEAD Q43-D-0099-02 | qubes-desktop-linux-common/qubesappmenusext/__init__.py:74 | Unbounded stdio buffering and missing timeouts in update_appmenus and remove_appmenus allow qubesd OOM in dom0 and lifecycle deadlocks

### Trust boundary and call chain
- **Trust boundary**:
  1. `GuiVM (sys-gui / sys-gui-gpu) -> dom0 (qubesd)` (opt-in separate GuiVM);
  2. `backup-restore-mgmt -> dom0 (qubesd)` (default Qubes OS 4.3 `85-admin-backup-restore.policy:17`, opt-in `--paranoid-mode` backup restore, **no `sys-gui` required**).
- **Call chain**:
  - **Path 1 (`GuiVM -> dom0`)**: Any qube using `sys-gui` triggers `create_on_disk` (`:114`), `remove_from_disk` (`:155-156`), `label_setter` (`:164`), `provides_network_setter` (`:181,:183`), `on_feature_*` (`:191,:209,:217,:227`), or `on_domain_start` (`:237,:246`) -> `update_appmenus` (`:59-84`) or `remove_appmenus` (`:86-110`) -> `await guivm.run_service_for_stdio(...)` (`:74,:100`) or `await guivm.run_for_stdio(...)` (`:81,:107`) -> `QubesVM.run_service_for_stdio` (`qubes-core-admin/qubes/vm/qubesvm.py:1912-1941`) / `QubesVM.run_for_stdio` (`:1960-1980`) -> `await p.communicate(input=input)` with `stdout=subprocess.PIPE, stderr=subprocess.PIPE`.
  - **Path 2 (`backup-restore-mgmt -> dom0` on default dom0-GUI Qubes 4.3)**:
    1. Compromised `@tag:backup-restore-mgmt` disposable creates a restored qube `R` via `admin.vm.Create.AppVM` (`85-admin-backup-restore.policy:5`).
    2. It calls `admin.vm.property.Set+guivm` (`85-admin-backup-restore.policy:17`) on `R` (`@tag:backup-restore-in-progress`), setting `R.guivm` to the running `backup-restore-mgmt` disposable itself (`qubes/ext/gui.py:84-90` only rejects loops; `R -> disp-restore -> dom0` is acyclic).
    3. `AppmenusExtension.provides_network_setter` (`:174-183`) immediately schedules `update_appmenus(R)` (`:183`), which sees `guivm.is_running() == True` and invokes either `disp-restore.run_for_stdio("qvm-appmenus --update --quiet --force -- " + R.name)` (`:81`) or (after advertising `supported-rpc.qubes.UpdateAppMenusFor=1` via `qubes.FeaturesRequest`, which `qubes/ext/supported_features.py:76-106` allows even for template-based DispVMs!) `disp-restore.run_service_for_stdio("qubes.UpdateAppMenusFor+" + R.name)` (`:74`).
    4. Inside the compromised `disp-restore` VM, the guest streams unbounded data on stdout/stderr into `qubesd`'s `p.communicate()` pipe in dom0.

### Attacker control, vulnerable code, and impact
- Attacker controls the stdout/stderr byte volume and completion time of `qubes.UpdateAppMenusFor`, `qubes.RemoveAppMenusFor`, or `qvm-appmenus` executed inside the non-dom0 `guivm` (or `backup-restore-mgmt` DispVM).
- Vulnerable code (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:72-84` and `:98-110`):
```python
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
```
(Identical pattern in `remove_appmenus` at `:98-110`.)
- **What goes wrong**:
  1. **dom0 `qubesd` memory exhaustion / OOM**: `run_service_for_stdio` and `run_for_stdio` buffer all stdout and stderr in `qubesd` heap memory until EOF (`p.communicate()`). `update_appmenus` and `remove_appmenus` discard stdout completely without passing `stdout=subprocess.DEVNULL`, and `sanitize_stderr_for_log(e.stderr)` (`qubes/utils.py:359`) slices `[:4096]` only **after** `communicate()` has buffered the entire stream. Streaming gigabytes from a compromised GuiVM or restore DispVM exhausts dom0 memory and triggers OOM-kill of `qubesd`, disrupting management of all qubes on the host.
  2. **Indefinite VM lifecycle deadlocks**: Because no `asyncio.wait_for(..., timeout=...)` wraps the calls, a stalling GuiVM permanently wedges:
     - `create_on_disk` (`:114`), blocking new VM/DispVM creation;
     - `remove_from_disk` (`:155-156`), blocking VM/DispVM deletion;
     - `on_domain_shutdown` (`:255` -> `collect_pending_tasks`), holding `_domain_stopped_lock` (`qubes/vm/qubesvm.py:1629`) and blocking `QubesVM._ensure_shutdown_handled()` so `QubesVM.start()` (`qubes/vm/qubesvm.py:1416`) can never restart the qube;
     - `on_domain_start` (`:237,:246`), holding `self.startup_lock` (`qubes/vm/qubesvm.py:1407`).

### Preconditions and unverified assumptions
- Path 1 requires an opt-in non-dom0 GuiVM (`sys-gui` / `sys-gui-gpu`).
- Path 2 requires opt-in `--paranoid-mode` backup restore of an untrusted backup on a default Qubes OS 4.3 system (no `sys-gui` needed); relies on `backup-restore-mgmt` retaining execution inside the restore disposable while calling `admin.vm.property.Set+guivm`.
- Note on Qubes threat model classification: availability/DoS attacks are generally lower severity than isolation breaks under Qubes XSA policy, though OOM-killing `qubesd` in dom0 breaks system-wide VM management across all qubes.

### Decisive verification observation
- Configure a throwaway non-dom0 VM `G` as `guivm` of a throwaway VM `V` (or set `R.guivm = disp-restore` during paranoid restore). Have `G`'s `qubes.UpdateAppMenusFor` handler (or `qvm-appmenus`) write a bounded test burst (e.g., 64 MiB) to stdout before exiting or sleep indefinitely without exiting. Measure `qubesd` RSS growth during the burst and observe whether `V.create_on_disk()` / `V.remove_from_disk()` / `V.shutdown()`+`V.start()` ever complete. With a fix (`stdout=subprocess.DEVNULL`, capped stderr read, and `asyncio.wait_for` timeout), `qubesd` RSS stays flat and lifecycle operations complete after the timeout.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `ADV:06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion` covers `qmemman` and `qubesdb-daemon` only.
  - `ADV:61-MEDIUM-core-qubes-getdate-...` covers `qubes.GetDate` timeout/singleflight only.
  - No prior report covers `qubesappmenusext` `run_service_for_stdio`/`run_for_stdio` OOM or lifecycle hangs.
- **Status: new.**

### Status in r44
- **Present identically in `r44`**: `r44/qubes-desktop-linux-common/qubesappmenusext/__init__.py` has the exact same calls in `update_appmenus` and `remove_appmenus`.

### Cross-repo variant check
- `qubesidx.py similar r43:qubes-desktop-linux-common/qubesappmenusext/__init__.py:AppmenusExtension.update_appmenus` and `qubesidx.py query --tree r43 'run_service_for_stdio without timeout unbounded stdout memory'`, plus direct grep of all `run_service_for_stdio` / `run_for_stdio` calls in `r43`:
  - `qubes-core-admin/qubes/vm/dispvm.py:506-513`: properly uses `asyncio.wait_for(..., timeout=timeout)` AND `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL`.
  - `qubes-core-admin/qubes/ext/audio.py:109-115`: properly passes `stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL` (target is stubdom; lacks `asyncio.wait_for` timeout — minor variant outside chunk).
  - `qubes-core-admin/qubes/vm/qubesvm.py:1744-1747` and `qubes/vm/mix/net.py:394-399`: wrap `run_service_for_stdio` in `asyncio.wait_for`, but do not pass `stdout=DEVNULL` or cap stderr (sibling unbounded-buffer variant outside chunk).
  - `qubes-core-admin/qubes/ext/pci.py:506-510`: calls `vm.run_service_for_stdio("qubes.DetachPciDevice", ...)` without `asyncio.wait_for` timeout or `stdout=DEVNULL` (sibling variant outside chunk).

### Confidence
- **high** — Unbounded `p.communicate()` buffering and absent timeouts are directly visible in `qubesappmenusext/__init__.py:74,81,100,107` and `qubes/vm/qubesvm.py:1912-1980`, contrasting with `dispvm.py:506-513` and `audio.py:109-115`.

---

## LEAD Q43-D-0099-03 | qubes-desktop-linux-common/qubesappmenusext/__init__.py:259 | on_template_postinstall ignores vm.guivm and runs qvm-sync-appmenus in dom0 without a timeout on guest qubes.FeaturesRequest

### Trust boundary and call chain
- **Trust boundary**: `untrusted StandaloneVM / TemplateVM -> dom0` (bypassing `vm.guivm = None` or `vm.guivm = sys-gui` isolation).
- **Call chain**:
  1. Under default policy (`qubes-core-admin/qubes-rpc-policy/90-default.policy:25`), any VM may call `qubes.FeaturesRequest` in `dom0`.
  2. A StandaloneVM or TemplateVM (`getattr(vm, "template", None) is None`) whose `qrexec` feature is initially unset/False writes `/features-request/qrexec = 1` in its untrusted QubesDB and invokes `qubes.FeaturesRequest`.
  3. `QubesMiscAPI.qubes_features_request()` (`qubes-core-admin/qubes/api/misc.py:42-69`) fires `features-request` asynchronously (`:66-68`) before calling `self.app.save()` (`:69`).
  4. `CoreFeatures.qubes_features_request()` (`qubes-core-admin/qubes/ext/core_features.py:220-235`) sets `vm.features["qrexec"] = True` and calls `await vm.fire_event_async("template-postinstall")` (`:235`).
  5. `AppmenusExtension.on_template_postinstall()` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:259-261`) unconditionally calls `await self.run_as_user(['qvm-sync-appmenus', vm.name])` locally in **dom0**.
  6. `AppmenusExtension.run_as_user()` (`:37-57`) executes `runuser -u <user> -- env DISPLAY=:0 qvm-sync-appmenus <vm.name>` and awaits `proc.wait()` (`:54`) with no timeout.
  7. In dom0, `qvm-sync-appmenus` (`qubes-desktop-linux-common/qubesappmenus/receive.py:376-422`) connects back to the untrusted guest's `qubes.GetAppmenus` (`:140`, no timeout) and `qubes.GetImageRGBA` (`:339-340`), parses untrusted desktop entries and icons in dom0, writes files under `~/.local/share/qubes-appmenus/<vm.name>/`, and runs `xdg-desktop-menu forceupdate`.

### Attacker control, vulnerable code, and impact
- A compromised StandaloneVM or TemplateVM on first `qrexec=1` advertisement triggers `on_template_postinstall` and controls all data and timing returned by `qubes.GetAppmenus` and `qubes.GetImageRGBA`.
- Vulnerable code (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:37-57` and `:259-261`):
```python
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
```
```python
    @qubes.ext.handler('template-postinstall')
    async def on_template_postinstall(self, vm, event):
        await self.run_as_user(['qvm-sync-appmenus', vm.name])
```
- **What goes wrong**:
  1. **GuiVM / headless isolation bypass**: Unlike `update_appmenus` (`:60-74`) and `remove_appmenus` (`:87-100`), `on_template_postinstall` completely ignores `vm.guivm` (as well as `vm.features.get('internal', False)` and `offline_mode`). Even when the user explicitly isolates an untrusted StandaloneVM from dom0's GUI stack (`vm.guivm = None` or `vm.guivm = sys-gui`, where `qubes.SyncAppMenus` policy redirects to `sys-gui`), the guest can force **dom0** itself to run `qvm-sync-appmenus`, pulling untrusted desktop files and 2048x2048 RGBA icons into dom0's root filesystem and running Pillow/qubesimgconverter and `xdg-desktop-menu` in dom0.
  2. **Unbounded hang in dom0**: `run_as_user` has no timeout on `await proc.wait()` (`:54`), and `receive.py:140` has no timeout on `qubes.GetAppmenus`. A stalling guest keeps `runuser` + `qvm-sync-appmenus` hung in dom0 and blocks `qubes.FeaturesRequest` prior to `self.app.save()` (`qubes/api/misc.py:69`) until the guest disconnects or shuts down.

### Preconditions and unverified assumptions
- Applies only to StandaloneVMs and TemplateVMs (`vm.template is None`; template-based AppVMs are rejected at `core_features.py:35-37`).
- Fires once when `vm.features['qrexec']` transitions from unset/False to True (`core_features.py:220,232`).
- In a standard dom0-GUI configuration where `vm.guivm == dom0`, `90-default.policy:64` already allows `@anyvm -> dom0` for `qubes.SyncAppMenus`, so the isolation-bypass aspect specifically affects qubes configured with `guivm = None` (headless) or `guivm = sys-gui` (separate GuiVM).

### Decisive verification observation
- Create a throwaway StandaloneVM `S` with `guivm=None` (or `guivm=sys-gui` with `qubes.SyncAppMenus` redirected away from dom0) and `qrexec` feature unset. Trigger `qubes.FeaturesRequest` with `qrexec=1` from `S`. Observe whether `dom0` spawns `qvm-sync-appmenus S` and initiates `qubes.GetAppmenus` / writes files under dom0 `~/.local/share/qubes-appmenus/S/`, and whether stalling `qubes.GetAppmenus` inside `S` keeps `runuser`/`qvm-sync-appmenus` hung in dom0 indefinitely.

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `AUDIT:entry-points-2026-12-17` documented disk exhaustion via direct `qubes.SyncAppMenus` in `receive.py` and listed `template-postinstall` as audited with no findings, missing the `vm.guivm` bypass and missing timeout in `on_template_postinstall`/`run_as_user`.
- **Status: new.**

### Status in r44
- **Present identically in `r44`**: `r44/qubes-desktop-linux-common/qubesappmenusext/__init__.py` has the exact same `run_as_user` and `on_template_postinstall`.

### Cross-repo variant check
- `qubesidx.py similar r43:qubes-desktop-linux-common/qubesappmenusext/__init__.py:AppmenusExtension.on_template_postinstall` and `qubesidx.py query --tree r43 'template-postinstall qvm-sync-appmenus run_as_user dom0'`:
  - Sibling in the same file: `AppmenusExtension.clone_disk_files` (`:116-120`) also calls `self.run_as_user(['qvm-appmenus', ...])` directly in dom0 without checking `vm.guivm` (admin-only trigger, functional bug).
  - Checked all other `template-postinstall` handlers in `r43`: grep confirms `AppmenusExtension.on_template_postinstall` is the only handler for `template-postinstall` in `r43`.

### Confidence
- **medium** — Code path is directly confirmed end-to-end, but severity is moderated by single-shot first-`qrexec` trigger on StandaloneVMs/TemplateVMs and default `90-default.policy:64` already allowing `qubes.SyncAppMenus` when `guivm=dom0`.

---

## LEAD Q43-D-0099-04 | qubes-desktop-linux-common/qubesappmenusext/__init__.py:174 | Unthrottled concurrent appmenu task spawning and missing GuiVM validation on feature/property updates enable dom0 process-storm DoS and cross-qube side effects

### Trust boundary and call chain
- **Trust boundary**: `backup-restore-mgmt -> dom0 / unrelated qubes` (default `85-admin-backup-restore.policy:15,17`, opt-in `--paranoid-mode` backup restore) and `delegated admin / GuiVM -> dom0` (any qube holding `admin.vm.feature.Set` or `admin.vm.property.Set` on a qube whose `guivm` is `dom0`).
- **Call chain**:
  1. Attacker invokes `admin.vm.feature.Set+menu-items`, `admin.vm.feature.Set+internal`, `admin.vm.property.Set+label`, or `admin.vm.property.Set+guivm` on a target qube `R` (`qubes-core-admin/qubes/api/admin.py:297-319,1176-1193`).
  2. Each Admin API call completes synchronously and fires the corresponding synchronous event (`property-set:label`, `property-set:guivm`, `domain-feature-set:menu-items`, `domain-feature-set:internal`).
  3. `AppmenusExtension.label_setter` (`:158-164`), `provides_network_setter` (`:174-183`), `on_feature_set_appmenus_dispvm` (`:202-209`), and `on_feature_set_internal` (`:219-227`) each call `self.collect_done_tasks(vm)` (which only reaps *already-finished* tasks) and unconditionally append a new concurrent `asyncio.ensure_future(self.update_appmenus(vm))` / `remove_appmenus(...)` to `self.vm_tasks[vm.name]`.
  4. When `R.guivm` is `dom0` (the default for newly created restored qubes), each future immediately spawns `runuser` -> `qrexec-rpc-multiplexer` -> `/etc/qubes-rpc/qubes.UpdateAppMenusFor` (or `RemoveAppMenusFor`) -> `qvm-appmenus` -> `xdg-desktop-menu` concurrently in **dom0**.
  5. Additionally, in `provides_network_setter` (`:174-183`), neither `qubes/ext/gui.py:84-90` nor `AppmenusExtension` checks whether `newvalue` is actually a GuiVM. Setting `R.guivm = V` for any unrelated existing VM `V` (e.g., `vault`, `work`) immediately causes `update_appmenus(R)` (`:67-84`) to either mutate `V.features['menu-update-pending-for']` (if `V` is halted; and `V.features['menu-remove-pending-for']` when changed away via `:181`) or execute `qrexec-client -d V "user:qvm-appmenus --update --quiet --force -- R"` inside `V` (if `V` is running).

### Attacker control, vulnerable code, and impact
- Attacker controls request rate and target `newvalue` of `guivm` (any existing non-loop `LocalVM` in `app.domains`).
- Vulnerable code (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:158-164,174-183,202-209,219-227`):
```python
    @qubes.ext.handler('property-set:label')
    def label_setter(self, vm, event, **kwargs):
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))
...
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
...
    @qubes.ext.handler('domain-feature-set:menu-items')
    def on_feature_set_appmenus_dispvm(self, vm, event, feature,
            value, oldvalue=None):
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))
...
    @qubes.ext.handler('domain-feature-set:internal')
    def on_feature_set_internal(self, vm, event, feature, value,
            oldvalue=None):
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        if value:
            self.vm_tasks[vm.name].append(
                asyncio.ensure_future(self.remove_appmenus(vm.name, vm.guivm)))
```
- **What goes wrong**:
  1. **Unbounded dom0 subprocess storm (DoS)**: Because each Admin API write returns immediately while leaving the heavy `qvm-appmenus` / Pillow / `xdg-desktop-menu` subprocess running in the background with no per-VM single-flight coalescing or concurrency limit, rapid writes from `@tag:backup-restore-mgmt` (or a delegated admin qube) spawn hundreds of concurrent Python/shell processes in dom0, exhausting dom0 CPU/RAM/PIDs and triggering concurrent directory races (e.g., `FileExistsError` in `qubesappmenus/__init__.py:343`).
  2. **Unauthorized side effects on unrelated VMs via `property-set:guivm`**: `@tag:backup-restore-mgmt` has write permission only on `@tag:backup-restore-in-progress`, not on unrelated qubes like `vault`. Pointing `R.guivm` at an unrelated qube `V` writes `menu-update-pending-for` / `menu-remove-pending-for` onto `V` (if halted) or runs `qvm-appmenus` via qrexec inside `V` (if running), and pointing `R.guivm` at `backup-restore-mgmt` itself pivots directly into `LEAD Q43-D-0099-02`.

### Preconditions and unverified assumptions
- Requires a caller permitted to invoke `admin.vm.feature.Set` or `admin.vm.property.Set` (`@tag:backup-restore-mgmt` during opt-in `--paranoid-mode` backup restore under default `85-admin-backup-restore.policy:15,17`, or a delegated admin qube). Not reachable from ordinary unprivileged AppVMs.

### Decisive verification observation
- From a caller with `admin.vm.feature.Set` on a test VM `R` (`guivm=dom0`), issue 50 back-to-back `admin.vm.feature.Set+menu-items` calls and observe the peak number of concurrent `qvm-appmenus` processes in `dom0` (without coalescing, dozens run simultaneously; with per-VM serialization/coalescing, at most 1 runs plus 1 queued refresh).
- From `@tag:backup-restore-mgmt` during a paranoid restore, call `admin.vm.property.Set+guivm` on `R` naming a halted unrelated VM `V` and inspect `V.features['menu-update-pending-for']` (on unpatched code, `R.name` is added to `V`'s features despite zero write policy on `V`).

### Duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `qubes-desktop-linux-common#83` only addresses skipping appmenu updates for auto-cleanup disposables; no prior issue/PR covers unthrottled concurrent `vm_tasks` process storms or cross-VM `guivm` pending-feature mutation / qrexec execution.
- **Status: new.**

### Status in r44
- **Present identically in `r44`** (and `r44` adds one additional handler `template_for_dispvms_setter` using the same unbounded `self.vm_tasks[vm.name].append(asyncio.ensure_future(...))` pattern).

### Cross-repo variant check
- `qubesidx.py similar r43:qubes-desktop-linux-common/qubesappmenusext/__init__.py:AppmenusExtension.provides_network_setter:174`, `...on_feature_set_appmenus_dispvm:202`, and `qubesidx.py query --tree r43 'asyncio ensure_future spawn subprocess on domain-feature-set or property-set'`, plus direct grep of `ensure_future` in `qubes-core-admin/qubes/ext/`:
  - `qubes-core-admin/qubes/ext/audio.py:120-142` (`property-set:audiovm`): checks `if newvalue == oldvalue: return` and only schedules `asyncio.ensure_future(self.set_stubdom_audiovm_domid(...))` for running HVM stubdoms with `audio-model` + `stubdom-qrexec`, passing `stdout=DEVNULL, stderr=DEVNULL` (no task cap, though bounded to running HVMs).
  - `qubes-core-admin/qubes/ext/utils.py:55,75,110,147` and `qubes/ext/block.py:637`: event-driven device auto-attach helpers, not triggered directly by repeated `admin.vm.feature.Set` writes.

### Confidence
- **medium** — Verified directly in source; scoped to callers with `admin.vm.feature.Set` / `admin.vm.property.Set` (e.g., paranoid backup restore or delegated admin) and primarily availability/DoS impact aside from the `guivm = self` pivot into `LEAD Q43-D-0099-02`.
