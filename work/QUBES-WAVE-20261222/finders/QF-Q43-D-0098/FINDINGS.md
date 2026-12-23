# Security Audit Findings: Chunk `Q43-D-0098`

Target: `qubes-desktop-linux-common/qubesappmenus/__init__.py:1-870` (tree `r43`, class `R43D`, 33 functions).

---

## LEAD Q43-D-0098-01 | qubes-desktop-linux-common/qubesappmenus/__init__.py:538 | Path traversal in `appicons_create()` / `template_for_file()` via unvalidated `menu-items` allows overwriting/re-tinting arbitrary PNGs outside the qube's icon directory

- **Trust boundary:** Untrusted backup archive (paranoid backup restore `@tag:backup-restore-mgmt`) or delegated management/GuiVM holding `admin.vm.feature.Set` -> `dom0` (or `GuiVM`) user running `qvm-appmenus`.
- **Call chain:**
  1. `admin.vm.feature.Set+menu-items` (`qubes-core-admin/qubes/api/admin.py:1176-1193`) accepts any printable ASCII (`\A[\x20-\x7E]*\Z`), including `/` and `..`, and is allowed for `@tag:backup-restore-mgmt` on `@tag:backup-restore-in-progress` (`qubes-core-admin/qubes-rpc-policy/85-admin-backup-restore.policy:15`) as well as delegated management/GuiVM policies (`admin-local-rwx`).
  2. `AppmenusExtension` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:202-208`) handles `domain-feature-set:menu-items` and runs `qubes.UpdateAppMenusFor+<vm>` -> `/usr/bin/qvm-appmenus --update --force --quiet -- <vm>` (`qubesappmenus/qubes.UpdateAppMenusFor:11`).
  3. `main()` (`qubesappmenus/__init__.py:853`) -> `Appmenus.appmenus_update()` (`__init__.py:698`) -> `Appmenus.appicons_create()` (`__init__.py:522-555`) -> `Appmenus.template_for_file()` (`__init__.py:105-111`) -> `qubesimgconverter.tint()` (`qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:336-341`).
- **Attacker control and vulnerable code:**
  The attacker controls space-separated entries in `vm.features['menu-items']` (or `src.features['default-menu-items']` copied by `appmenus_init()` at `__init__.py:611-612`). Neither `appicons_create()` nor `template_for_file()` checks for `/` or directory containment:

  ```python
  # qubesappmenus/__init__.py:105-111
      @staticmethod
      def template_for_file(template_dirs, name):
          """Find first template named *name* in *template_dirs*"""
          for tpl_dir in template_dirs:
              path = os.path.join(tpl_dir, name)
              if os.path.exists(path):
                  return path
  ```

  ```python
  # qubesappmenus/__init__.py:537-555
          if whitelist:
              expected_icons = [os.path.splitext(x)[0] + '.png'
                                for x in whitelist]
          ...
          for icon in expected_icons:
              src_icon = self.template_for_file(srcdirs, icon)
              if not src_icon:
                  continue

              dst_icon = os.path.join(dstdir, icon)
              if not os.path.exists(dst_icon) or force or \
                      os.path.getmtime(src_icon) > os.path.getmtime(dst_icon):
                  qubesimgconverter.tint(src_icon, dst_icon, vm.label.color)
  ```

  In contrast to `_appmenus_create_onedir()` (`__init__.py:361`), which matches whitelist entries against `os.path.basename(x)` of actual directory listings, `appicons_create()` joins each untrusted whitelist entry directly onto `tpl_dir` and `dstdir`. An entry like `../../<other-vm>/apps.icons/<app>.desktop` or `/home/user/any.png` escapes `apps.tempicons` and `apps.icons`: `template_for_file()` finds the outside file and `qubesimgconverter.tint(src_icon, dst_icon, vm.label.color)` overwrites `dst_icon` with a re-tinted Pillow PNG (re-tinting another qube's menu icon in place, or copying a tinted version of any readable image to a sibling path `../...` writable by the dom0/GuiVM user). Additionally, because `qubesimgconverter.Image.load_from_file_pil` calls `PIL.Image.open(src)`, a path pointing at an attacker-influenced non-PNG image file elsewhere in dom0/GuiVM would be parsed by Pillow.
- **Preconditions & unverified assumptions:**
  - Requires an entity able to set `menu-items` (or `default-menu-items`) containing `/` on a non-internal, non-auto-cleanup qube: e.g., an untrusted backup restored in paranoid mode (`85-admin-backup-restore.policy:15`), or a compromised management qube / GuiVM with `admin.vm.feature.Set`. An ordinary unprivileged AppVM cannot set `menu-items` on itself under default policy.
  - Because `qubes.UpdateAppMenusFor` passes `--force`, `appicons_create(..., force=True)` re-tints even when `src_icon == dst_icon` (equal mtimes).
  - Unverified assumption: whether `qvm-backup-restore --paranoid-mode` strips or rejects `/` in `menu-items` before issuing `admin.vm.feature.Set` (previous tracker advisory `ADV:21` noted the full backup-restore chain was not run live).
- **Decisive observation for verification:**
  Set `menu-items` on a test qube with a red label to include `../../<other-qube>/apps.icons/<icon>.desktop`, run `qvm-appmenus --update --force <test-qube>`, and verify whether `<other-qube>/apps.icons/<icon>.png` bytes change (re-tinted red) before the fix and remain byte-identical after filtering out any entry containing `/` (or checking resolved containment under `srcdir`/`dstdir`).
- **Duplicate check:**
  **Already reported (open upstream PR, unpatched in `r43` and `r44`).** Found in `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `QubesOS/qubes-issues#11324` (closed as not planned by this audit on 4 Dec 2026)
  - `QubesOS/qubes-desktop-linux-common#84` (open PR: `appmenus: keep appicons_create() inside the icons directory`)
  - `ADV:21-LOW-dom0-appicons-path-traversal` (`tracker/advisories/02-outside-threat-model-worth-fixing/21-LOW-dom0-appicons-path-traversal.md`)
  - `ADV:03-LOW-qubes-mcp-menu-items-dom0-png-retint`
  Note: PR #84 adds `if '/' not in x` only in `appicons_create()`, leaving `template_for_file()` itself without a basename/containment guard (safe while `appicons_create` is its sole caller, though guarding both or rejecting `os.path.basename(x) != x` / `x in ('.', '..')` is cleaner).
- **Other tree (`r44`) status:**
  **Affected (identical code)** at `r44/qubes-desktop-linux-common/qubesappmenus/__init__.py:105-111` (`template_for_file`) and `562-580` (`appicons_create`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-desktop-linux-common/qubesappmenus/__init__.py:Appmenus.appicons_create` and `Appmenus.template_for_file` top hits: `icons_dir`, `template_icons_dirs`, `appmenus_update`, `appmenus_create`, `appicons_remove`, `_appmenus_create_onedir`, `appmenus_init`, `main`, `BaseVM.icon`, and on `r44`: `receive.py:process_appmenus_templates`, `receive.py:retrieve_appmenus_templates`. Checked: `_appmenus_create_onedir` (`__init__.py:361,365`) compares `os.path.basename(x) in whitelist` and is immune; `receive.py:process_appmenus_templates` (`receive.py:172-173`) enforces `assert '/' not in name` from `line_rx`; `main --remove` is a distinct variant (see `LEAD Q43-D-0098-03`).
  - `qubesidx.py query --tree all 'os.path.join untrusted path traversal directory escape shutil.rmtree'`: checked hits `qubes-core-admin/qubes/storage/reflink.py:_remove_empty_dir`, `qubes/vm/qubesvm.py:QubesVM.relative_path`, `qubes/utils.py:remove_file`, `qubes/ext/block.py:BlockDevice._sanitize`, `qubes-linux-utils/qrexec-lib/pack.c:sanitize_remote_filename`; none share the `menu-items` traversal bug.
- **Confidence:** **high** — directly confirmed in both `r43` and `r44` source, and already reproduced in dom0 in prior tracker proof for PR #84.

---

## LEAD Q43-D-0098-02 | qubes-desktop-linux-common/qubesappmenus/__init__.py:367 | Unchecked guest `.desktop` filename length and unbounded `xdg-desktop-menu` argv allow any untrusted qube via `qubes.SyncAppMenus` to trigger uncaught `ENAMETOOLONG` / `E2BIG` and dom0 CPU/menu-update DoS

- **Trust boundary:** Compromised guest (`@anyvm`, e.g., AppVM, StandaloneVM, TemplateVM) -> `dom0` (or `GuiVM`) running `qvm-sync-appmenus` / `qvm-appmenus`.
- **Call chain:**
  1. Under default Qubes OS policy (`qubes-core-admin/qubes-rpc-policy/90-default.policy:64`), `qubes.SyncAppMenus * @anyvm dom0 allow` lets **any** running qube invoke `/etc/qubes-rpc/qubes.SyncAppMenus` -> `/usr/bin/qvm-sync-appmenus` (`qubesappmenus/receive.py:392-422`) in dom0 without user confirmation.
  2. `receive.py:get_appmenus()` (`receive.py:124-203`) accepts up to `appmenus_line_count = 100000` lines (`receive.py:59`) and entry names matching `([a-zA-Z0-9._-]+?)(?:\.desktop)?:` up to `appmenus_line_size = 1024` bytes (`receive.py:58,162`), with no length cap on `name` other than the filesystem's `NAME_MAX` (255 bytes) when `create_template()` writes `<name>.desktop` into `apps.templates/` (`receive.py:279,322`).
  3. `receive.py:main()` calls `appmenusext.appmenus_update(vm)` (`receive.py:422`) -> `Appmenus.appmenus_update()` (`__init__.py:693-714`) -> `Appmenus.appmenus_create()` (`__init__.py:295-325`) -> `Appmenus._appmenus_create_onedir()` (`__init__.py:327-459`), and later `qvm-appmenus --all --update` (`__init__.py:806-855`) or `qubes.UpdateAppMenusFor+<vm>` calls the same path.
- **Attacker control and vulnerable code:**
  Any guest can send arbitrary numbers (up to 99,999 per call) and lengths (up to 247 bytes before `.desktop`) of desktop entry names via `qubes.SyncAppMenus`. Two distinct unhandled failure/DoS paths exist in `_appmenus_create_onedir()`:

  **Path A — Filename length expansion causing uncaught `OSError(ENAMETOOLONG)`:**
  ```python
  # qubesappmenus/__init__.py:237-242
          assert appmenu_basename.endswith('.desktop')
          if dispvm:
              prefix = self.qubes_dispvm_desktop
          else:
              prefix = self.qubes_vm_desktop
          return '.'.join((prefix, vm_name_escape(str(vm)), appmenu_basename))
  ```
  ```python
  # qubesappmenus/__init__.py:367-379
          for appmenu in appmenus:
              appmenu_basename = os.path.basename(appmenu)
              fname = os.path.join(appmenus_dir,
                                   self.desktop_name(vm, appmenu_basename,
                                                     dispvm=dispvm))
              try:
                  if self.write_desktop_file(vm, appmenu, fname, dispvm):
                      changed_appmenus.append(fname)
              except DispvmNotSupportedError:
                  # remove DispVM-incompatible entries
                  with contextlib.suppress(FileNotFoundError):
                      os.unlink(fname)
  ```
  `receive.py` succeeds in creating `apps.templates/<240-char-name>.desktop` (248 bytes <= `NAME_MAX` 255). `_appmenus_create_onedir()` then prefixes it with `org.qubes-os.vm.` (16 bytes) or `org.qubes-os.dispvm.` (20 bytes) plus `vm_name_escape(vm.name)` (up to 63 bytes for a 31-char VM name) plus `.` (1 byte), producing a basename up to `20 + 63 + 1 + 248 = 332` bytes (> 255). `write_desktop_file()` (`__init__.py:168-174`) executes `open(destination_path, "w")` with no `OSError` catch, raising unhandled `OSError: [Errno 36] File name too long`. Because `appmenus_update()` (`__init__.py:699`) does not catch exceptions on `vm` itself and `main()` (`__init__.py:813-855`) has no per-VM exception handler in `--all --update`, a single overlong template entry from one guest crashes `appmenus_update(vm)` (skipping `xdg-desktop-menu forceupdate` and, for a TemplateVM, skipping all child AppVM menu updates) and aborts any dom0 `qvm-appmenus --all --update` or `--all --create` run before remaining qubes are processed.

  **Path B — Unbounded `xdg-desktop-menu` argv causing uncaught `OSError(E2BIG)` and `O(N^2)` dom0 shell CPU stall:**
  ```python
  # qubesappmenus/__init__.py:428-454
          if anything_changed or force:
              # Only call ‘xdg-desktop-menu’ if it has at least one file argument
              do_anything = False
              try:
                  desktop_menu_cmd = ['xdg-desktop-menu', 'install']
                  if not refresh_cache:
                      desktop_menu_cmd.append('--noupdate')
                  desktop_menu_cmd.append(directory_file)
                  if (directory_changed and not changed_appmenus) or force:
                      if target_appmenus:
                          desktop_menu_cmd.extend(
                              os.path.join(appmenus_dir, x)
                              for x in target_appmenus)
                          do_anything = True
                  elif changed_appmenus:
                      desktop_menu_cmd.extend(changed_appmenus)
                      do_anything = True
                  if do_anything:
                      desktop_menu_env = os.environ.copy()
                      desktop_menu_env['LC_COLLATE'] = 'C'
                      subprocess.check_call(
                          desktop_menu_cmd,
                          env=desktop_menu_env)
              except subprocess.CalledProcessError:
                  vm.log.warning("Problem creating appmenus for %s", vm.name)
  ```
  (Same pattern in `_do_remove_appmenus()` at `__init__.py:273-284`.) When an unwhitelisted guest (any StandaloneVM, TemplateVM, or AppVM without `menu-items` set) sends `N` distinct entries in one `qubes.SyncAppMenus` call (up to 99,999 entries, since each entry needs only `a<N>.desktop:Name=x`), `_appmenus_create_onedir()` passes all `N` full paths in one `execve` argv list. Around `N ≈ 10,000–20,000` (exceeding Linux `ARG_MAX` ≈ 2 MiB), `subprocess.check_call` raises unhandled `OSError(errno.E2BIG)` (only `CalledProcessError` is caught). Below `ARG_MAX` (e.g., `N = 5,000`), `xdg-desktop-menu install` runs an `O(N^2)` shell loop (`for desktop_file in $desktop_files; do grep '^'$basefile'$' $tmpfile ...`) and spawns `basename`/`grep`/`cp`/`awk` per file in dom0, consuming dom0 CPU for minutes and stalling `AppmenusExtension.collect_pending_tasks()` during VM removal/shutdown.
- **Preconditions & unverified assumptions:**
  - `qubes.SyncAppMenus` is allowed from `@anyvm` to `dom0` by default (`90-default.policy:64`).
  - For Path A and Path B to reach `write_desktop_file` / `xdg-desktop-menu`, the attacker's entry must survive the whitelist filter at `__init__.py:359-365`. That holds automatically whenever `'menu-items'` is not set on the qube (StandaloneVMs created without a template, newly created/custom VMs without `menu-items`, or VMs where the user cleared `menu-items`). By default, template-based AppVMs inherit `menu-items` from `default-menu-items` via `appmenus_init()` (`__init__.py:610-612`), which filters out unwhitelisted entries unless the VM has no `menu-items` feature (or is itself a TemplateVM/StandaloneVM without `menu-items`).
  - Unverified assumption: exact default `menu-items` presence on freshly created `StandaloneVM` and `TemplateVM` qubes (for `StandaloneVM`, `appmenus_init` has `src=None` so `menu-items` is NOT set by default; for `TemplateVM`, `qvm-template-postprocess` sets `menu-items` from `whitelisted-appmenus.list` if present).
- **Decisive observation for verification:**
  1. From a guest without `menu-items` (e.g., a StandaloneVM), invoke `qubes.SyncAppMenus` sending one line `<235*'a'>.desktop:Name=test`. Observe `receive.py` writing `<235*'a'>.desktop` into `apps.templates/` and `appmenus_update` crashing with uncaught `OSError: [Errno 36] File name too long` in `write_desktop_file()`, followed by `qvm-appmenus --all --update` aborting on that VM before updating subsequent VMs.
  2. From the same guest, send 25,000 short entries (`e0.desktop:Name=x` .. `e24999.desktop:Name=x`) in a single `qubes.SyncAppMenus` call and observe uncaught `OSError: [Errno 7] Argument list too long` (`E2BIG`) from `subprocess.check_call` in `_appmenus_create_onedir()`.
- **Duplicate check:**
  **New.** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `AUDIT:entry-points-2026-12-17` covers unbounded **disk storage** of icons in `apps.tempicons/` (`receive.py`) and notes `appicons_create()` doubles icon storage when `menu-items` is unset, but does **not** report `desktop_name()` `ENAMETOOLONG` crashing `appmenus_update` / `qvm-appmenus --all --update` or `E2BIG` / `O(N^2)` `xdg-desktop-menu` argv exhaustion in `_appmenus_create_onedir()` / `_do_remove_appmenus()`.
- **Other tree (`r44`) status:**
  **Affected (identical code)** at `r44/qubes-desktop-linux-common/qubesappmenus/__init__.py:229-242` (`desktop_name`), `254-292` (`_do_remove_appmenus`), `367-379` & `428-454` (`_appmenus_create_onedir`), and `841-881` (`main`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-desktop-linux-common/qubesappmenus/__init__.py:Appmenus._appmenus_create_onedir` and `qubesidx.py query --tree all 'xdg-desktop-menu menu-items desktop file icon tint'`: checked `_do_remove_appmenus` (`__init__.py:273-284`, same unbatched `xdg-desktop-menu` argv issue), `appmenus_create`, `appmenus_update`, `appmenus_remove`, `desktop_name`, `write_desktop_file`, and `qubes-core-agent-linux/qubes-rpc/nautilus/qvm_dvm_nautilus.py` (unrelated guest file manager extension).
- **Confidence:** **high** for the unwhitelisted StandaloneVM / non-whitelisted-qube trigger (`ENAMETOOLONG` and `E2BIG` follow mechanically from `NAME_MAX=255` and `ARG_MAX=2MiB` with zero validation in `receive.py` or `__init__.py`); **medium** for severity because default template-based AppVMs have `menu-items` set which filters unwhitelisted entries, limiting the default-config cross-qube trigger primarily to StandaloneVMs or unwhitelisted VMs (and to dom0-side `--all --update` breakage).

---

## LEAD Q43-D-0098-03 | qubes-desktop-linux-common/qubesappmenus/__init__.py:825 | Unvalidated raw VM name in `main()` `--remove` passes directly to `shutil.rmtree(os.path.join(basedir, str(vm)))`, enabling arbitrary `~/.local/share` directory deletion when chained with unprotected `menu-remove-pending-for`

- **Trust boundary:** Compromised GuiVM (e.g., `sys-gui` with `admin-local-rwx`), or paranoid backup-restore management DispVM (`@tag:backup-restore-mgmt` with `admin.vm.feature.Set` on `@tag:backup-restore-in-progress`), -> `GuiVM` (or `dom0` if an admin/delegated caller sets `menu-remove-pending-for` on a VM or invokes `qvm-appmenus --remove` / `qubes.RemoveAppMenusFor`).
- **Call chain:**
  1. `qubes-core-admin/qubes/ext/admin.py:29-34` defines `PROHIBITED_FEATURES`, which omits `menu-remove-pending-for` (and `menu-update-pending-for`). `admin.vm.feature.Set` (`qubes-core-admin/qubes/api/admin.py:1176-1193`) allows any printable ASCII `[\x20-\x7E]*`, including `..` and `/` (e.g., `..` or `../../.ssh`).
  2. When a VM starts (`domain-start`), `AppmenusExtension.on_domain_start()` (`qubes-desktop-linux-common/qubesappmenusext/__init__.py:232-238`) reads `vm.features.get('menu-remove-pending-for', '').split()` and calls `await self.remove_appmenus(to_remove, guivm=vm)` (`qubesappmenusext/__init__.py:86-110`):
     - If `vm` supports `qubes.RemoveAppMenusFor` (or is `AdminVM`), `qubesd` runs `qubes.RemoveAppMenusFor+<to_remove>` -> `/usr/bin/qvm-appmenus --remove --quiet -- <to_remove>` (`qubesappmenus/qubes.RemoveAppMenusFor:11`). Note that qrexec's `RPCNAME_ALLOWED_CHARSET` (`A-Za-z0-9+-._`, `qubes-core-qrexec/qrexec/__init__.py:50`) permits `.` and `..`!
     - If `vm` does not advertise `supported-rpc.qubes.RemoveAppMenusFor`, `qubesappmenusext/__init__.py:107` falls back to `await guivm.run_for_stdio("qvm-appmenus --remove --quiet -- " + vm_name)`, where `/` and even shell metacharacters are not blocked by qrexec service-arg parsing at all.
  3. Inside `qubesappmenus/__init__.py:813-827`, `main()` handles `--remove` without validating `vm` as a syntactically valid Qubes VM name (unlike non-remove actions at line 832 which look up `args.app.domains[vm]`):
     `main()` -> `appmenus_remove(vm)` -> `appicons_remove(vm)` -> `shutil.rmtree(os.path.join(basedir, str(vm)))`.
- **Attacker control and vulnerable code:**
  ```python
  # qubesappmenus/__init__.py:813-828
      for vm in domains:
          if str(vm) == 'dom0':
              continue
          # allow multiple actions
          # for remove still use just VM name (str), because VM may be already
          # removed.
          if args.remove:
              if isinstance(vm, qubesadmin.vm.QubesVM):
                  vm = vm.name
              appmenus.appmenus_remove(vm)
              appmenus.appicons_remove(vm)
              try:
                  shutil.rmtree(os.path.join(basedir, str(vm)))
              except FileNotFoundError:
                  pass
  ```
  (Also `appmenus_remove()` at `__init__.py:491,502` and `appicons_remove()` at `__init__.py:566-568` call `shutil.rmtree(os.path.join(basedir, str(vm), ...))` without checking `str(vm)`.)

  Because `str(vm)` is never checked against Qubes VM name rules (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, or even rejecting `.`, `..`, and `/`), passing:
  - `vm = "."` executes `shutil.rmtree("~/.local/share/qubes-appmenus/.")` (deleting all appmenus/icons/templates for every qube on the system),
  - `vm = ".."` executes `shutil.rmtree("~/.local/share/qubes-appmenus/..")` (recursively deleting the entire `~/.local/share/` directory of the dom0/GuiVM user, including `~/.local/share/applications`, `~/.local/share/keyrings`, etc.!),
  - `vm = "../../.config"` (via direct CLI or non-RPC `run_for_stdio` path) recursively deletes arbitrary directories writable by the user.
  In addition, on `r44`, the newly added `_remove_menu_files(vm)` (`r44 __init__.py:512-532`) constructs `'user-' + prefix + '-' + vm_name + '.menu'` without escaping `vm_name` in the old-format branch, allowing `../` traversal in `os.unlink()` as well if `vm` contains `/`.
- **Preconditions & unverified assumptions:**
  - Under default Qubes OS without a GuiVM, `qubes.RemoveAppMenusFor` is not allowed from untrusted guests in `90-default.policy`, and `dom0` never receives `domain-start` (`on_domain_start` runs for starting VMs, not `dom0`), so triggering this in **dom0** requires either: (a) an entity invoking `qvm-appmenus --remove` with untrusted VM name input, or (b) a future/custom policy allowing `qubes.RemoveAppMenusFor` against dom0.
  - When a VM runs `on_domain_start` (e.g., a newly restored VM during paranoid backup restore where `@tag:backup-restore-mgmt` holds `admin.vm.feature.Set` on `@tag:backup-restore-in-progress` per `85-admin-backup-restore.policy:15`, OR a VM managed by a compromised `mgmtvm` with `admin.vm.feature.Set`), setting `menu-remove-pending-for` to `..` on a restored/managed qube causes `qubesd` on that qube's first boot (`on_domain_start`, `qubesappmenusext/__init__.py:237`) to invoke `qubes.RemoveAppMenusFor+..` (or `qvm-appmenus --remove --quiet -- ..`) **inside that qube** — wait: if the backup-restored qube is configured as a GuiVM or has `qubes-desktop-linux-common` installed (which is installed in standard GuiVM templates and, as checked in `EXP-U7/shipped/fedora-44-xfce`, is installed in `fedora-44-xfce`!), then starting that restored qube triggers `qubesd` to execute `qvm-appmenus --remove --quiet -- ..` inside it, wiping its `~/.local/share/`! And if a management VM has `admin.vm.feature.Set` on a GuiVM (or if a compromised GuiVM sets `menu-remove-pending-for` to `..` on another qube it manages, or on a qube whose `menu-remove-pending-for` is processed when it starts), `..` traverses out of `basedir` and wipes `~/.local/share/`.
  - Note also: in `qubesappmenusext/__init__.py:107`, if the target VM lacks `supported-rpc.qubes.RemoveAppMenusFor`, `guivm.run_for_stdio("qvm-appmenus --remove --quiet -- " + vm_name)` runs in a shell (`vm_name` unquoted), which is even more severe (arbitrary command execution in the target VM on boot from `menu-remove-pending-for`), though that line lives outside chunk `Q43-D-0098`. Inside chunk `Q43-D-0098`, validating `vm` in `main()` / `appmenus_remove()` / `appicons_remove()` against Qubes VM naming rules (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, matching `qubes.vm.validate_name`) eliminates the `shutil.rmtree` directory traversal directly at the sink.
- **Decisive observation for verification:**
  Run `qvm-appmenus --remove -- ..` (with `XDG_DATA_HOME` pointed at a scratch directory containing `qubes-appmenus/` and a sibling file `sentinel.txt` in `$XDG_DATA_HOME`) and verify that `shutil.rmtree(os.path.join(basedir, '..'))` deletes `sentinel.txt` and the entire `$XDG_DATA_HOME` directory before the fix, and is rejected with a validation error without touching `$XDG_DATA_HOME` after adding VM-name validation.
- **Duplicate check:**
  **New.** Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/`:
  - `work/AUDIT-DLC-81-NEON/FINDINGS.md` noted as a fix recommendation for PR #81's F1 (`menu-update-pending-for`) that `menu-remove-pending-for` is also absent from `PROHIBITED_FEATURES`, but did **not** identify or report the unvalidated `vm` -> `shutil.rmtree(os.path.join(basedir, str(vm)))` path traversal in `qubesappmenus/__init__.py:819-827` (`main --remove`) or the `..` deletion of `~/.local/share/`.
- **Other tree (`r44`) status:**
  **Affected (identical `--remove` code, plus unescaped `vm_name` in new `_remove_menu_files`)** at `r44/qubes-desktop-linux-common/qubesappmenus/__init__.py:512-532` (`_remove_menu_files`), `485-509` (`appmenus_remove`), `585-593` (`appicons_remove`), and `847-856` (`main`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r43:qubes-desktop-linux-common/qubesappmenus/__init__.py:main` and `r44:qubes-desktop-linux-common/qubesappmenus/__init__.py:main`: top hits include `AppmenusExtension.remove_appmenus` (`qubesappmenusext/__init__.py:86-110`, which passes `vm_name` unvalidated to `qubes.RemoveAppMenusFor+` and unquoted to `run_for_stdio`), `Appmenus.appmenus_remove`, `Appmenus.appicons_remove`, and `qubes.UpdateAppMenusFor`.
  - `qubesidx.py query --tree all 'os.path.join untrusted path traversal directory escape shutil.rmtree'`: checked `qubes-core-admin/qubes/storage/reflink.py:_remove_empty_dir` (internal storage pool path), `qubes/vm/qubesvm.py:QubesVM.relative_path` (validated `vm.name`), `qubes/utils.py:remove_file` (helper taking internal paths), `qubes/backup.py:Backup.__del__` (own `tempfile.mkdtemp` path). None accept an unvalidated raw VM name string into `shutil.rmtree`.
- **Confidence:** **high** for the code defect in `main()` (`__init__.py:819-827` literally passes unvalidated `str(vm)` to `shutil.rmtree(os.path.join(basedir, str(vm)))`, trivially deleting `$XDG_DATA_HOME` on `vm=".."`), **medium** for cross-boundary reachability under default Qubes OS because `dom0` itself never fires `domain-start` and `qubes.RemoveAppMenusFor` has no default guest allow policy — cross-boundary exploitation requires a delegated admin/mgmtvm or paranoid backup-restore context targeting a VM that runs `on_domain_start` (such as a GuiVM or a restored qube with `qubes-desktop-linux-common` installed).
