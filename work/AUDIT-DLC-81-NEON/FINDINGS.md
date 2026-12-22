# Security and Regression Audit: `QubesOS/qubes-desktop-linux-common#81`

- **PR:** `QubesOS/qubes-desktop-linux-common#81` ("Serve menu templates to GUIVMs from dom0", author `@fepitre`, base `992d022cd39b`, head `496945d1cec977c2660b83a8d3ca480451595a98`, 4 commits)
- **Companion PR:** `QubesOS/qubes-core-admin-client#534` ("Handle more access errors", merged, head `02e525b17b89`)
- **Requested by:** `@marmarek` (22 Dec 2026 18:07 UTC)
- **Audit verdict:** **Do not merge as-is.** The tar wire framing (`templates_archive` / `extract_templates`) and shell argument passing (`-- "$1"`) are clean, and companion PR #534 is clean, but PR #81 introduces **2 real security issues** (`[sec:mid]`, crossing GuiVM -> dom0 / GuiVM-A -> GuiVM-B and `@anyvm` -> dom0 boundaries) and **6 functional/concurrency/hardening bugs** (`1 [bug:high]`, `2 [bug:mid]`, `3 [bug:low]`) affecting normal GuiVM operation.

## Executive Summary

| ID | Tag | Summary | Boundary / Impact | Status |
|---|---|---|---|---|
| F1 | `[sec:mid]` | `on_feature_set_menu_update_pending` + `update_pending()` lacks `target.guivm == vm` check and `menu-update-pending-for` is not in `PROHIBITED_FEATURES` | Compromised GuiVM -> dom0 & other GuiVMs: arbitrary `UpdateAppMenusFor` execution, cross-GuiVM feature write, `domain-start` crash via `dom0`, shutdown-hang DoS | Confirmed (unit + live `perf3bm` policy & `PROHIBITED_FEATURES`) |
| F2 | `[sec:mid]` | `90-default-appmenus.policy` (`@anyvm dom0 allow`) + overbroad `templates_allowed()` + double-buffered `io.BytesIO` tar | Any untrusted `@anyvm` -> dom0 (even with no GuiVM): template/dvm-template/next-template name & archive disclosure, O(N) qube-existence timing oracle, dom0 CPU/RAM amplification | Confirmed (unit + live KSM-free `perf3bm`) |
| F3 | `[bug:high]` | `fetch_templates()` in GuiVM wipes `qubes-start.desktop` and all `SyncAppMenus` templates/icons of StandaloneVMs & AppVMs | Normal GuiVM regression: dom0 store is empty when `SyncAppMenus` targets `sys-gui` or after `create_on_disk`; next `qvm-appmenus` run replaces local dirs with empty archive | Confirmed (`verify_pr81_findings.py`) |
| F4 | `[bug:mid]` | Named `DispVM` in GuiVM whose disposable template is managed by dom0 gets zero base-template menus | Normal GuiVM regression: `hasattr(dvm, 'template')` swallows `QubesPropertyAccessError`, stopping traversal before base TemplateVM despite `test_163` allowing it in dom0 | Confirmed (`verify_pr81_findings.py` with real `QubesVM`) |
| F5 | `[bug:mid]` | Non-atomic double `os.rename()` swap in `fetch_templates()` without locking | Concurrency race in GuiVM: shared template `apps.templates` momentarily disappears (`get_available_filenames` returns empty -> uninstalls appmenus) or fails with `ENOTEMPTY` | Confirmed (`verify_pr81_findings.py`) |
| F6 | `[bug:low]` | `prepare_store()` migrates stale `old_dir` on `create_on_disk` / `clone_disk_files`, and follows symlinks as root | Stale template inheritance for reused VM names; dom0 root symlink-following `chown`/`chmod`/`copyfile` (defense-in-depth / hardening; dom0 user -> root is not a QSB boundary in default Qubes) | Confirmed (`verify_pr81_findings.py`) |
| F7 | `[bug:low]` | Cross-repo regression: `qubes-desktop-linux-manager` (`qubes-new-qube`) hardcodes `~/.local/share/qubes-appmenus/{template}/apps.tempicons/` | New templates/apps in dom0 store icons under `/var/lib/qubes/vm-templates/<tpl>/apps.tempicons/`, so `qubes-new-qube` will miss their icons unless updated | Confirmed (code inspection) |
| F8 | `[bug:low]` | Minor robustness & packaging notes (`local_name == 'dom0'` vs `qubesd_connection_type == 'socket'`, O(N^2) `queue_guivm_updates`, empty-user silent exit 0 in `qubes.GetAppMenuTemplates`, `qubes-artwork` undeclared dependency) | Edge-case breakage on non-`dom0` hostname (observed live on `perf3bm`), unnecessary `qubesd` load on template sync, minor script/packaging gaps | Confirmed (unit + live `perf3bm`) |

---

## Security Findings

### F1 `[sec:mid]`: Compromised GuiVM can trigger arbitrary `UpdateAppMenusFor` in dom0 / other GuiVMs, mutate another GuiVM's features, crash VM startup, and hang shutdown via `menu-update-pending-for`

- **Security grounds:**
  - **Attacker & control:** A compromised GuiVM (e.g. `sys-gui`), which under the standard Qubes GuiVM Salt policy (`qubes-mgmt-salt-dom0-virtual-machines/qvm/template-gui.jinja:59-64`) holds `admin-local-rwx` (including `admin.vm.feature.Set *`) on itself and on every `@tag:guivm-<guivm>` qube.
  - **Boundary crossed:** GuiVM -> **dom0** and GuiVM-A -> **GuiVM-B**.
  - **Precondition:** A system with a configured GuiVM (`sys-gui` / `sys-gui-gpu` / `sys-gui-vnc`), or any VM granted `admin.vm.feature.Set` on itself or a running VM. `menu-update-pending-for` is not in `qubes.ext.admin.PROHIBITED_FEATURES` (verified on `qubes-core-admin` `main` and live Qubes 4.3.2 `perf3bm`).
  - **Demonstrated impact:**
    1. **Cross-boundary RPC execution (`GuiVM -> dom0` and `GuiVM-A -> GuiVM-B`):** `update_pending(self, vm)` (`qubesappmenusext/__init__.py:314-329`) iterates `vm.features.get('menu-update-pending-for', '').split()` and calls `await self.update_appmenus(vm.app.domains[to_update])` without checking `target.guivm == vm`. By contrast, `on_domain_start` (`qubesappmenusext/__init__.py:346`) explicitly constrains `pending_remove` to `guivm=vm`. Because PR #81 adds `on_feature_set_menu_update_pending` (`qubesappmenusext/__init__.py:331-338`), any `admin.vm.feature.Set+menu-update-pending-for` on a running VM immediately executes `qubes.UpdateAppMenusFor+<target>` in `target.guivm` (e.g. `dom0` for `vault`, or a running `sys-gui-b` for `secret-b`).
    2. **Cross-GuiVM state mutation (`GuiVM-A -> stopped GuiVM-B`):** If `target.guivm` is a stopped GuiVM (`sys-gui-b`), `update_appmenus` appends `target.name` into `sys-gui-b.features['menu-update-pending-for']`.
    3. **Unhandled `AttributeError` crashing VM start:** Setting `menu-update-pending-for` to `dom0` (or a `RemoteVM`, which also lacks `guivm`) causes `update_appmenus(app.domains['dom0'])` to raise `AttributeError: 'AdminVM' object has no attribute 'guivm'`. When triggered during `on_domain_start` (`qubesappmenusext/__init__.py:349`), `qubes/vm/qubesvm.py:1723-1738` catches the exception, aborts startup, and kills the starting VM.
    4. **Dom0 / other-GuiVM task storm & shutdown hang:** `pending_update` is not deduplicated or bounded, and every `admin.vm.feature.Set` appends a new concurrent task to `self.vm_tasks[vm.name]`. Setting `'vault ' * N` repeatedly launches parallel `qvm-appmenus --update --force` loops in dom0 (or another GuiVM), and blocks `on_domain_shutdown` (`collect_pending_tasks`).
- **Affected locations:**
  - `qubesappmenusext/__init__.py:314-338` (`update_pending`, `on_feature_set_menu_update_pending`)
  - `qubes-core-admin/qubes/ext/admin.py:30-35` (`PROHIBITED_FEATURES`)
- **Verification & observed output:**
  - Live policy check on `perf3bm` (`logs/perf3bm_live_e2e.log`, `logs/perf3bm_live_policy_and_icons.log`):
    - `PROHIBITED_FEATURES: ['deferred-netvm-original', 'preload-dispvm', 'preload-dispvm-completed', 'preload-dispvm-in-progress']`
    - `GuiVM (default-dvm) -> default-dvm admin.vm.feature.Set+menu-update-pending-for => AllowResolution (target=dom0)`
  - Deterministic tests `test_F2a_compromised_guivm_triggers_dom0_and_other_guivm_updates`, `test_F2b_menu_update_pending_for_dom0_crashes_on_domain_start`, and `test_F2c_prohibited_features_missing_menu_pending` (`scripts/verify_pr81_findings.py`, `logs/verify_pr81_findings.log`): confirmed `dom0` executed `qubes.UpdateAppMenusFor+vault` twice, `sys-gui-b.features['menu-update-pending-for']` was mutated to `'secret-b'`, and `on_domain_start` raised `AttributeError` on `'dom0'`.
- **Recommended fix (design):**
  1. In `update_pending(self, vm)`, resolve `target = vm.app.domains[to_update]`, skip unless `getattr(target, 'guivm', None) == vm`, and deduplicate `pending_update` (`dict.fromkeys`).
  2. Prohibit non-AdminVM callers from setting or removing `menu-update-pending-for` and `menu-remove-pending-for` (either in `qubes.ext.admin.PROHIBITED_FEATURES` in `qubes-core-admin`, or via an `admin-permission:admin.vm.feature.Set` / `Remove` handler in `AppmenusExtension` that denies non-`AdminVM` callers).

---

### F2 `[sec:mid]`: Default `@anyvm dom0 allow` policy + overbroad `templates_allowed()` leaks template/dvm-template names & archives, exposes an O(N) qube-existence timing oracle, and enables dom0 CPU/RAM amplification from any untrusted qube

- **Security grounds:**
  - **Attacker & control:** Any untrusted AppVM or DispVM (`@anyvm`, e.g., `untrusted`, `sys-net`, `anon-whonix`, `dispXXXX`), even on default Qubes OS systems where no GuiVM is configured.
  - **Boundary crossed:** Untrusted guest (`@anyvm`) -> **dom0** (information disclosure of VM/template topology and dom0 resource exhaustion).
  - **Precondition:** Default installation of PR #81 (`qubesappmenus/90-default-appmenus.policy` installs `qubes.GetAppMenuTemplates * @anyvm dom0 allow`).
  - **Demonstrated impact:**
    1. **Template, disposable-template, and next-template disclosure to non-GuiVMs:** In `templates_allowed(vm, caller)` (`qubesappmenus/__init__.py:934-942`), the condition `if qube.name != caller and (guivm is None or guivm.name != caller): continue` enters the `while` loop for `qube.name == caller` even when `caller` is not a GuiVM. Any ordinary AppVM or DispVM can therefore probe candidate names and retrieve `rc=0` plus the full tar archive of itself, its `template`, and (for a DispVM) both its disposable template and base template. On live `perf3bm`, non-GuiVM AppVM `default-dvm` (`guivm=dom0`) received `rc=0`, 552,960 bytes, 121 files for `fedora-44-xfce`. Furthermore, because `templates_allowed` walks `qube.template` rather than `active_template`, if an administrator switches a running qube's `template` property in dom0 before reboot, the running qube can immediately read the new template's name, `.desktop` files, and icons.
    2. **Arbitrary qube-existence timing oracle:** In `main()` (`qubesappmenus/__init__.py:994-1006`), `args.app.domains[vm]` is evaluated before checking whether `caller` is allowed. A non-existent qube name fails immediately after 1 `qubesd` call (`admin.vm.List`), whereas any existing unauthorized qube (`vault`, `archlinux`, `sys-whonix`, `dispXXXX`) proceeds into `templates_allowed()`, which iterates every domain in `vm.app.domains` and makes `N` uncached `admin.vm.property.Get+guivm` IPC calls to `qubesd` (`cache_enabled` is `False`). (Stderr is not forwarded from dom0 services because `qrexec-daemon-common.c:479` sets `stderr_fd = -1`, so only exit code and timing are observable; additionally `qubes.GetAppMenuTemplates+dom0` exits `0` vs `2` for others.)
    3. **Dom0 CPU, `qubesd`, and RAM amplification DoS:** Because `@anyvm` is allowed by policy, any untrusted qube can repeatedly spawn `python3 /usr/bin/qvm-appmenus` in dom0 and trigger `O(N)` uncached `qubesd` IPC calls per invocation. Worse, `templates_archive()` (`qubesappmenus/__init__.py:907-925`) constructs the entire tar archive in an in-memory `io.BytesIO()` buffer and returns `data.getvalue()` (two full copies in dom0 RAM simultaneously). Since `qubes.SyncAppMenus` is also `@anyvm dom0 allow` (accepting up to 100,000 lines in `receive.py`, with `qubesimgconverter.ICON_MAXSIZE = 2048`), an untrusted VM can either request its own template (~540 KB x 2 per concurrent call on `perf3bm`) or bloat its own `apps.tempicons` via `qubes.SyncAppMenus` and concurrently invoke `qubes.GetAppMenuTemplates+<self>` to amplify dom0 memory usage.
- **Affected locations:**
  - `qubesappmenus/90-default-appmenus.policy:6`
  - `qubesappmenus/__init__.py:903-925` (`templates_archive`), `928-942` (`templates_allowed`), `981` (`dom0` skip), `994-1009` (`main`)
- **Verification & observed output:**
  - Live KSM-free bare-metal Qubes 4.3.2 (`perf3bm`, `BOOT_ID=7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `KSM=0`, 30 domains):
    - `PolicyCache` evaluation (`logs/perf3bm_live_e2e.log`): `default-dvm -> dom0 qubes.GetAppMenuTemplates+<any>` evaluated to `AllowResolution` for all tested arguments.
    - `qubesd` scan timing (`templates_allowed` core): non-existent `min=7.42 ms, median=8.23 ms, max=10.28 ms` vs existing unauthorized `min=23.23 ms, median=25.18 ms, max=48.80 ms` (**3.1x median ratio, zero overlap**).
    - Full end-to-end subprocess `--export-templates` with stock `local_name='dom0'` (`logs/perf3bm_live_stock_dom0.log`):
      - Own template (`fedora-44-xfce`): `rc=0 bytes=552960 members=121 dt=345.4ms`
      - `dom0`: `rc=0 bytes=0 dt=196.6ms`
      - Non-existent (`does-not-exist-xyz`, 15 runs): `rc=2 min=184.7ms median=195.6ms max=210.7ms`
      - Existing unauthorized (`archlinux`, 15 runs): `rc=2 min=202.6ms median=213.1ms max=233.2ms` (**+17.4 ms median delta**, scaling linearly with domain count).
  - Deterministic unit tests `test_F1a_policy_allows_anyvm_to_dom0`, `test_F1b_non_guivm_appvm_and_dispvm_can_fetch_templates`, `test_F1c_existence_oracle_query_asymmetry` (`scripts/verify_pr81_findings.py`, `logs/verify_pr81_findings.log`): 0 vs 27 `guivm` property reads.
- **Recommended fix (design):**
  1. Do not allow `@anyvm` in `90-default-appmenus.policy`. Keep `qubes.GetAppMenuTemplates` denied by default and allow it per GuiVM in `50-gui-{{ vmname }}.policy` (`template-gui.jinja`), just like `qubes.GetAppmenus`, `qubes.GetImageRGBA`, and `admin.vm.List`.
  2. In `templates_allowed(vm, caller)`, restrict `qube.name == caller` to actual GuiVMs (or require `caller` to be a GuiVM before checking existence of `vm`), and reject `dom0` with exit 2 instead of silently exiting 0.
  3. Stream the tar directly to `sys.stdout.buffer` via `tarfile.open(fileobj=sys.stdout.buffer, mode='w|')` instead of `io.BytesIO()` + `data.getvalue()`, and enable `args.app.cache_enabled = True` (or query `admin.vm.List` / properties in a single pass) to eliminate O(N) uncached `qubesd` churn.

---

## Functional, Concurrency, and Hardening Findings

### F3 `[bug:high]`: `fetch_templates()` in GuiVM wipes `qubes-start.desktop` and locally synced `SyncAppMenus` templates/icons of StandaloneVMs and AppVMs

- **Affected locations:** `qubesappmenus/__init__.py:96-138` (`source_dir`, `fetch_templates`), `qubesappmenus/__init__.py:678-693` (`appmenus_init`), `qubesappmenusext/__init__.py:168-177` (`create_on_disk`), with standard GuiVM policy `qubes-mgmt-salt-dom0-virtual-machines/qvm/template-gui.jinja:26`.
- **Mechanism:**
  1. Under `template-gui.jinja`, `qubes.SyncAppMenus` from any `@tag:guivm-sys-gui` qube is redirected to `target=sys-gui`. Thus `receive.py` writes synced `.desktop` templates and icons for a StandaloneVM (or AppVM with local `.desktop` entries) into `sys-gui`'s `~/.local/share/qubes-appmenus/<vm>/`, leaving dom0's `/var/lib/qubes/appvms/<vm>/apps.templates/` empty.
  2. Similarly, `create_on_disk` creates empty `apps.templates`/`apps.tempicons` in dom0 for a new StandaloneVM/TemplateVM and never runs `qvm-appmenus --init` in dom0 (unlike `clone_disk_files`), so `qubes-start.desktop` is created only locally in `sys-gui` during the first `UpdateAppMenusFor`.
  3. On the next `qvm-appmenus` invocation in `sys-gui` (e.g. label change, Qube Settings `--get-available`, `menu-items` update), `source_dir(vm)` calls `fetch_templates(vm)`, receives dom0's empty tar archive (`rc=0`), and atomically replaces `apps.templates` and `apps.tempicons` with empty directories, deleting `qubes-start.desktop` and all synced apps/icons.
- **Verification:** `test_F3_guivm_standalone_sync_and_init_wiped_by_empty_dom0_store` (`scripts/verify_pr81_findings.py`, `logs/verify_pr81_findings.log`) — `['myapp.desktop', 'qubes-start.desktop']` and `['myapp.png']` wiped to `[]`.
- **Recommended fix (design):** Make dom0 the single authoritative template store (route `qubes.SyncAppMenus` to `dom0` for all qubes and run `--init` in dom0 in `create_on_disk` for template-less qubes, using `queue_guivm_updates` to notify GuiVMs), OR avoid overwriting local GuiVM-synced templates when dom0 does not manage sync for that qube.

### F4 `[bug:mid]`: Named `DispVM` in GuiVM cannot traverse a dom0-owned disposable template to fetch base-template menus

- **Affected locations:** `qubesappmenus/__init__.py:140-163` (`templates_dirs`, `template_icons_dirs`), `qubes-core-admin-client/qubesadmin/base.py:263-270`, `qubesadmin/exc.py:243`.
- **Mechanism:** `test_163_templates_given_to_their_guivm_only` explicitly designs `templates_allowed` in dom0 for `dispvm (guivm=sys-gui) -> dvm (guivm=other/dom0) -> template (guivm=None/dom0)`. However, inside `sys-gui`, `templates_dirs(dispvm)` calls `hasattr(dvm, 'template')`. Because `sys-gui` has no `admin.vm.property.Get` access to `dvm`, `QubesVM.__getattr__` raises `QubesPropertyAccessError` (a subclass of `AttributeError`), so `hasattr(dvm, 'template')` silently returns `False`. `sys-gui` fetches only `dispvm` and `dvm` (typically empty) and never fetches the base TemplateVM, leaving the named DispVM with zero apps/icons.
- **Verification:** `test_F4_named_dispvm_in_guivm_misses_base_template` (`scripts/verify_pr81_findings.py`, `logs/verify_pr81_findings.log`) using real `qubesadmin.vm.QubesVM` — fetched `['disp1', 'dvm-tpl']` only and yielded `[]`.
- **Recommended fix (design):** Have `qubes.GetAppMenuTemplates+<vm>` export the resolved/merged template chain for `<vm>` (or a manifest of ancestors) from dom0, so a GuiVM only ever calls `qubes.GetAppMenuTemplates+<vm>` for qubes it directly shows and never needs Admin API access to intermediate disposable templates or base templates.

### F5 `[bug:mid]`: Non-atomic double-rename swap race in `fetch_templates()` can silently uninstall appmenus or fail with `ENOTEMPTY`

- **Affected locations:** `qubesappmenus/__init__.py:128-138` (`fetch_templates`), `251` (`get_available_filenames`), `410-490` (`_appmenus_create_onedir`).
- **Mechanism:** `fetch_templates()` moves the existing `dest/apps.templates` out of the way (`os.rename(path, tmp/apps.templates.old)`) and then moves the new directory in (`os.rename(tmp/apps.templates, path)`) with no locking. When two processes in `sys-gui` run concurrently on qubes sharing a template (e.g. concurrent `qubes.UpdateAppMenusFor` tasks launched by `qubesappmenusext`, or `qubes-manager` alongside `UpdateAppMenusFor`), `dest/apps.templates` momentarily does not exist:
  1. A concurrent `get_available_filenames` sees `os.path.isdir(x) == False` and yields no templates, causing `_appmenus_create_onedir` to treat all installed `.desktop` files as stale and uninstall them.
  2. A concurrent `fetch_templates` hits `OSError: [Errno 39] Directory not empty` on the second `os.rename`, aborting halfway (leaving `apps.templates` and `apps.tempicons` mismatched).
- **Verification:** `test_F5_fetch_templates_non_atomic_swap_race` (`scripts/verify_pr81_findings.py`, `logs/verify_pr81_findings.log`) deterministically confirms both `os.path.isdir(tpl_path) == False` during the window and `OSError: [Errno 39] Directory not empty`.
- **Recommended fix (design):** Take an advisory `fcntl.flock` on a lockfile under `dest` around the fetch/swap (and/or use an atomic symlink flip so readers never observe a missing directory).

### F6 `[bug:low]` (bug + dom0 hardening): `prepare_store()` migrates stale `old_dir` on `create_on_disk`/`clone_disk_files`, and follows symlinks as root

- **Affected locations:** `qubesappmenusext/__init__.py:71-110, 168-191` (`prepare_store`, `migrate_templates`, `create_on_disk`, `clone_disk_files`).
- **Mechanism:**
  1. **Stale migration on newly created or cloned qubes:** `create_on_disk` and `clone_disk_files` call `prepare_store()`, which migrates files from `~user/.local/share/qubes-appmenus/<vm.name>/` whenever `/var/lib/qubes/.../<vm.name>/apps.templates` is created. If a previously removed qube with the same name left templates in dom0's home directory (e.g. a qube whose `guivm` was `sys-gui`, where `remove_appmenus` never cleaned dom0's `~/.local/share/qubes-appmenus/<name>`), the new/cloned qube silently inherits stale `.desktop` templates and icons. Migration should only run on `domain-load`, not on `create_on_disk` or `clone_disk_files`.
  2. **Symlink-following operations as root (hardening):** `prepare_store()` runs as `root` inside `qubesd`. `os.path.isdir(path)` followed by `os.chown(path, -1, gid)` and `os.chmod(path, 0o2775)` follows symlinks; `migrate_templates()` does not check `os.path.islink(old_dir)` and has an `islink` -> `shutil.copyfile` TOCTOU window followed by `os.chown(new_path, uid, gid)` and `os.chmod(new_path, 0o664)`. Under default Qubes OS, dom0 `user` already has passwordless `sudo`, so dom0 `user` -> `root` is not a QSB security boundary; this is a defense-in-depth hardening defect for hardened dom0 setups without passwordless `sudo`.
- **Verification:** `test_F6a_create_on_disk_migrates_stale_old_dir` and `test_F6b_prepare_store_follows_symlink_on_dir_and_old_dir` (`scripts/verify_pr81_findings.py`, `logs/verify_pr81_findings.log`).

### F7 `[bug:low]` (cross-repo regression): `qubes-desktop-linux-manager` (`qubes-new-qube`) hardcodes `~/.local/share/qubes-appmenus/{template}/apps.tempicons/`

- **Affected locations:** `qubes-desktop-linux-manager/qubes_config/new_qube/application_selector.py:70-73`, `template_handler.py:333-340`.
- **Mechanism:** `qubes-manager/qubesmanager/appmenu_select.py:101-136` passes `--file-field Icon`, so it transparently picks up PR #81's updated `get_available()` Icon path (`/var/lib/qubes/vm-templates/<tpl>/apps.tempicons/<icon>.png`). However, `qubes-new-qube` in `qubes-desktop-linux-manager` omits `--file-field Icon` and hardcodes `~/.local/share/qubes-appmenus/{template}/apps.tempicons/{file_name_root}.png`. Once PR #81 moves new templates' icons in dom0 to `/var/lib/qubes/vm-templates/<tpl>/apps.tempicons/`, `qubes-new-qube` in dom0 will fail to display icons for newly installed templates or newly synced apps unless updated (check whether companion `qubes-desktop-linux-manager#353` already updates this).

### F8 `[bug:low]`: Minor robustness, performance, and packaging observations

1. **`app.local_name == 'dom0'` vs `app.qubesd_connection_type == 'socket'` (`qubesappmenus/__init__.py:100, 1003`, `receive.py:442`):** `QubesLocal.local_name` falls back to `os.uname()[1]` in dom0. On systems where dom0's hostname was renamed (observed live on `perf3bm`, where `app.local_name == 'perf3bm'`), `source_dir`, `--export-templates`, and `queue_guivm_updates` all misidentify dom0 as a remote VM and fail. While changing dom0's hostname is not officially supported in Qubes, using `app.qubesd_connection_type == 'socket'` (matching `qvm-backup` and `qvm-template-postprocess`) is cleaner and avoids depending on the hostname.
2. **`queue_guivm_updates` O(N^2) uncached `qubesd` calls & non-atomic RMW (`receive.py:392-408`):** Calling `qube.appvms` in a BFS loop causes `qubesadmin.vm.QubesVM.appvms` to scan all domains with uncached `admin.vm.property.Get+template` on every node (O(N^2) IPC calls); `vm.derived_vms` (`qubesadmin/vm/__init__.py:450`) builds the hierarchy in a single pass. Also `receive.py:406-408` performs a non-atomic read-modify-write on `menu-update-pending-for`, and queues `auto_cleanup` DispVMs even though `appmenus_create` skips them.
3. **`qubes.GetAppMenuTemplates` silent exit 0 if `id -u == 0` and `qubes` group has no member (`qubesappmenus/qubes.GetAppMenuTemplates:8-12`):** Missing `else exit 1` exits 0 with empty stdout if `$user` is empty.
4. **`receive.py` vs `template_file_re` leading-dot inconsistency (`receive.py:156` vs `__init__.py:49`):** `receive.py` accepts leading `.` in `line_rx` while `template_file_re` rejects it (safe: hidden files are skipped during export).
5. **Icon removal (`496945d1ce`) & `qubes-artwork` dependency:** On live `perf3bm`, `qubes-artwork` ships `dispvm-*.png` in `hicolor/48x48/devices/` and `dispvm-*.svg` in `hicolor/scalable/apps/`, so `%post`'s `xdg-icon-resource uninstall --size 48 dispvm-*` (which targets `hicolor/48x48/apps/`) removes only the legacy 48x48 copies without disturbing `qubes-artwork`'s icons. However, `rpm_spec/desktop-linux-common.spec.in` and `debian/control` do not declare `Requires: qubes-artwork`, so minimal installs without `qubes-artwork` would lack `dispvm-<label>` directory icons.

---

## Verified-Safe / Clean-Checked Areas

1. **Wire framing & tar extraction (`qubesappmenus/__init__.py:880-900`):** Binary length-prefixed tar framing isolates `.desktop`/`.png` contents from filenames (newlines, NUL bytes, `%`, `=`, `[Desktop Entry]` inside file payloads cannot inject additional entries). `extract_templates()` uses `mode='r|'` (rejects compressed gzip/bz2/xz streams, preventing decompression bombs), uses `tar.extractfile()` + `open(..., 'wb')` rather than `tar.extract()` (no mode/setuid/owner/symlink extraction), requires `member.isfile()` (rejects symlinks, hardlinks, FIFOs, devices, nested directories), and enforces `template_file_re` with `\A...\Z` (rejects absolute paths, `..`, `.`, double slashes, hidden files, and trailing newlines). Verified by `test_CLEAN_extract_templates_rejects_all_malicious_tar_members` and `test_CLEAN_tar_framing_isolates_special_content`.
2. **`templates_archive()` filtering & metadata scrubbing (`qubesappmenus/__init__.py:903-925`):** Skips symlinks (`os.path.islink`), non-regular files (`not os.path.isfile`), and non-matching names; clears `uid`/`gid`/`uname`/`gname` so dom0 usernames are not leaked in tar headers.
3. **`qubes.GetAppMenuTemplates` shell script & argument handling:** Uses `-- "$1"`, so option-like qrexec arguments (e.g. `+--all`, `+--remove`) are parsed as positional `VMNAME` and rejected; empty argument exits `2`; `sh -n` passes; git mode is `100755`; `runuser -u "$user"` verified on live `perf3bm` to preserve `QREXEC_REMOTE_DOMAIN`. Verified by `test_CLEAN_get_appmenu_templates_script_arg_injection`.
4. **qrexec dom0 stderr isolation (`qubes-core-qrexec/daemon/qrexec-daemon-common.c:479`):** `req.stderr_fd = -1` for dom0 RPC services, so error strings (`'X' is not an existing qube` vs `Cannot give menu templates of 'X'`) are not returned to calling VMs.
5. **`get_available()` Icon path expansion (`qubesappmenus/__init__.py:284-290`):** Rewrites only `Icon` entries prefixed with `%VMDIR%/apps.icons/`; `receive.py` enforces `[a-zA-Z0-9._-]+.png` (no `/`), and `qubes-manager/qubesmanager/appmenu_select.py:134-138` handles the resulting absolute path cleanly.
6. **Storage cleanup & backup/restore interaction (`qubes-core-admin/qubes/vm/qubesvm.py:2715`, `qubes/backup.py`, `qubesadmin/backup/restore.py`):** `remove_from_disk` uses `shutil.rmtree(self.dir_path)` so `apps.templates`/`apps.tempicons` inside `/var/lib/qubes/.../<vm>` are cleaned up on `qvm-remove`; backup/restore does not restore untrusted `apps.templates` directories into `dir_path`.
7. **Companion `qubes-core-admin-client#534` (head `02e525b17b`, merged):** `get_if_allowed`, `check_with_template_if_allowed`, `contains_if_allowed`, device-list `QubesDaemonAccessError` handling, and `KeyError`-subclass `__str__` overrides are clean and do not cache access-denied errors. All 89 unit tests in `qubesadmin.tests.{devices,errors,features,tags}` pass (`logs/pr534_unittests.log`).
8. **PR #81 own test suite & packaging:** All 40 unit tests in `qubesappmenus.tests` pass (`logs/pr81_unittests.log`); `make && make DESTDIR=... install` succeeds with exact expected permissions (`0755` for `/etc/qubes-rpc/qubes.GetAppMenuTemplates`, `0644` for `/etc/qubes/policy.d/90-default-appmenus.policy`, `logs/make_install_check.log`); `rpm_spec/desktop-linux-common.spec.in` and `debian/qubes-desktop-linux-common.install` list all new files consistently (`logs/packaging_check.log`).
