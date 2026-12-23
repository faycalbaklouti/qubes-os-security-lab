# Findings — Chunk Q44-G-0161

Target: `qubes-desktop-linux-common/qubesappmenus/__init__.py:1-894` (`r44`, compared against `r43`).

## LEAD Q44-G-0161-01 | qubes-desktop-linux-common/qubesappmenus/__init__.py:562 | Path traversal via `vm.features['menu-items']` in `appicons_create()` re-tints PNGs outside `icons_dir`

- **Trust boundary & call chain:** Delegated management qube / Admin API caller with `admin.vm.feature.Set+menu-items` (or untrusted backup archive with crafted `menu-items`/`default-menu-items`) -> dom0/GuiVM desktop user.
  - `qubes-core-admin/qubes/api/admin.py:1530-1565` (`vm_feature_set`) -> fires `domain-feature-set:menu-items` -> `qubes-desktop-linux-common/qubesappmenusext/__init__.py:216-223` (`on_feature_set_menu_items`) -> `update_appmenus` (`:59-84`) -> `qubes.UpdateAppMenusFor+<vm>` -> `qubesappmenus/__init__.py:880` (`main`) -> `appmenus_update` (`:723`) -> `appicons_create` (`:534-583`) -> `template_for_file` (`:105-111`) -> `qubesimgconverter.tint` (`:578`).
- **Attacker control & vulnerable code:** An attacker who can set `vm.features['menu-items']` (or a template's `default-menu-items`) supplies entries containing `/` or `..` (allowed by `vm_feature_set`'s `[\x20-\x7E]*` check).
  ```python
  # qubes-desktop-linux-common/qubesappmenus/__init__.py:105-111
      @staticmethod
      def template_for_file(template_dirs, name):
          """Find first template named *name* in *template_dirs*"""
          for tpl_dir in template_dirs:
              path = os.path.join(tpl_dir, name)
              if os.path.exists(path):
                  return path
  ```
  ```python
  # qubes-desktop-linux-common/qubesappmenus/__init__.py:562-578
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
  Because neither `appicons_create()` nor `template_for_file()` rejects `/` or `..`, `os.path.join()` resolves an absolute path or `../../` traversal identically from both `srcdirs` (`apps.tempicons`) and `dstdir` (`apps.icons`), causing `qubesimgconverter.tint()` to overwrite an existing dom0/GuiVM user PNG (including another qube's menu icon) in place with `vm.label.color`. A single `../` can write a re-tinted copy into a sibling directory.
- **Preconditions & unverified assumptions:** Under Qubes OS defaults, `menu-items` is not accepted via `qubes.FeaturesRequest` and `admin.vm.feature.Set` is denied to ordinary qubes, so reaching this across a trust boundary requires a delegated management qube policy (e.g., third-party `qubes-mcp`) or restoring a VM from an untrusted backup carrying `menu-items`/`default-menu-items`. Impact is bounded to re-tinting existing PNGs (no arbitrary byte write or code execution).
- **Decisive verification observation:** With a test qube whose `menu-items` contains a relative `../../` or absolute path pointing to a sibling PNG outside `icons_dir`, running `Appmenus().appicons_create(vm, force=True)` alters the external PNG's SHA-256 and pixel color before the fix and leaves the external PNG untouched after rejecting entries containing `/`.
- **Duplicate check (`history.tsv` & `ref/tracker`):** **Already reported (open PR, unfixed in `r44`).** Matches `ADV:21-LOW-dom0-appicons-path-traversal` (`ref/tracker/advisories/02-outside-threat-model-worth-fixing/21-LOW-dom0-appicons-path-traversal.md`), `ADV:03-LOW-qubes-mcp-menu-items-dom0-png-retint`, closed issue `QubesOS/qubes-issues#11324`, and open PR `QubesOS/qubes-desktop-linux-common#84`.
- **`r43` check:** Same vulnerable code in `r43` at `template_for_file` (`:105-111`) and `appicons_create` (`:509-558`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenus/__init__.py:Appmenus.appicons_create -k 8`: checked `receive.py:process_appmenus_templates` (`:285-373`, validates `appmenu_name` without `/`), `_appmenus_create_onedir` (`:327-459`, filters `os.path.basename(x) in whitelist`, safe), and `appicons_remove` (`:585-593`, covered in LEAD-02).
  - `qubesidx.py query --tree r44 -k 8 'os.path.join untrusted feature filename icon path traversal'`: checked `qubes-linux-utils/qrexec-lib/unicode.c:validate_path` (`:166-239`, explicitly validates path components), `qubes-linux-utils/qrexec-lib/pack.c:sanitize_remote_filename` (`:55-63`), and `qubes-core-qrexec/qrexec/policy/parser.py:AbstractParser._fix_filepath` (`:1639-1649`, local policy parser only). No unfixed cross-repo variant found.
- **Confidence:** `high` — deterministic path traversal confirmed directly from source and already proven in tracker records (security severity under Qubes defaults remains low due to `menu-items` trust boundary).

## LEAD Q44-G-0161-02 | qubes-desktop-linux-common/qubesappmenus/__init__.py:847 | Unvalidated VM name on `--remove` lets `..` or `.` traverse out of `basedir` into `shutil.rmtree`

- **Trust boundary & call chain:** Delegated management qube / Admin API caller setting `menu-remove-pending-for` on a GuiVM (or restoring an untrusted backup carrying `menu-remove-pending-for`, or a custom policy permitting `qubes.RemoveAppMenusFor`) -> GuiVM/dom0 desktop user.
  - `qubes-desktop-linux-common/qubesappmenusext/__init__.py:246-251` (`on_domain_start` reads `vm.features.get('menu-remove-pending-for', '').split()`) -> `remove_appmenus(to_remove, guivm=vm)` (`:86-110`) -> `qubes.RemoveAppMenusFor+<to_remove>` (`qubesappmenus/qubes.RemoveAppMenusFor:11,14`) -> `qubesappmenus/__init__.py:847-857` (`main`), `:485-509` (`appmenus_remove`), `:585-593` (`appicons_remove`).
- **Attacker control & vulnerable code:** When `--remove` is specified, `main()` deliberately bypasses `args.app.domains[vm]` (since the qube may already be removed) and never validates `str(vm)` with `qubes.vm.validate_name` or checks for `.` / `..` / `/`. Critically, `.` and `..` are permitted by qrexec's `RPCNAME_ALLOWED_CHARSET` as service arguments without requiring `/`.
  ```python
  # qubes-desktop-linux-common/qubesappmenus/__init__.py:485-503
      def appmenus_remove(self, vm, refresh_cache=True):
          appmenus_dir = self.appmenus_dir(vm)
          if os.path.exists(appmenus_dir):
              ...
              shutil.rmtree(appmenus_dir)
  ```
  ```python
  # qubes-desktop-linux-common/qubesappmenus/__init__.py:585-593
      def appicons_remove(self, vm):
          if not os.path.exists(self.icons_dir(vm)):
              return
          shutil.rmtree(self.icons_dir(vm))
  ```
  ```python
  # qubes-desktop-linux-common/qubesappmenus/__init__.py:847-857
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
  - If `vm == '..'`, `appmenus_remove('..')` deletes `~/.local/share/apps` if it exists, `appicons_remove('..')` deletes `~/.local/share/apps.icons` if it exists, and line 855 calls `shutil.rmtree(os.path.join(basedir, '..'))`, which recursively deletes **all files and subdirectories inside `~/.local/share`** (including `qubes-appmenus` itself and user data/applications/keyrings under `~/.local/share`), then raises `FileNotFoundError` when trying to `rmdir` the now-missing `qubes-appmenus/..` path — which line 856 **silently catches**, exiting 0.
  - If `vm == '.'`, line 855 deletes every qube's appmenus directory under `~/.local/share/qubes-appmenus/` before raising `OSError(EINVAL)`.
  - If `vm` contains `/` (via CLI or legacy `run_for_stdio`), `os.path.join(basedir, str(vm))` deletes any user-writable directory (including `$HOME` for an absolute path).
  - Note: `_remove_menu_files` (`:511-532`) prepends `'user-' + prefix + '-'` before `vm_name` prior to `os.path.join`, so it does not escape `applications-merged`.
- **Preconditions & unverified assumptions:** Under Qubes OS defaults, `qubes.RemoveAppMenusFor` is not allowed to `@anyvm` and `menu-remove-pending-for` is not settable via `qubes.FeaturesRequest`. Cross-boundary exploitation therefore requires either a delegated policy/Admin API caller able to invoke `qubes.RemoveAppMenusFor` or set `menu-remove-pending-for` on a GuiVM, or an untrusted backup restore preserving `menu-remove-pending-for` on a GuiVM (whether `qvm-backup-restore --paranoid-mode` strips `menu-remove-pending-for` was not verified in this tree, as `BackupRestore` lives outside `qubes-core-admin/qubes/backup.py`).
- **Decisive verification observation:** Running `qvm-appmenus --remove -- ..` (with `XDG_DATA_HOME` pointed at a throwaway directory containing sibling files next to `qubes-appmenus/`) deletes the sibling files under `$XDG_DATA_HOME` and exits 0 before the fix; after validating `vm` against Qubes VM name rules (`[a-zA-Z][a-zA-Z0-9_.-]*`), `--remove -- ..` and `--remove -- .` are rejected with non-zero exit and leave `$XDG_DATA_HOME` intact.
- **Duplicate check (`history.tsv` & `ref/tracker`):** **New** — no mention in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **`r43` check:** Same vulnerable code in `r43` at `appmenus_remove` (`:485-509`), `appicons_remove` (`:560-568`), and `main` (`:817-827`, `shutil.rmtree` at `:825`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenus/__init__.py:main -k 8` and `Appmenus.appmenus_remove -k 8`: checked `qubesappmenusext/__init__.py:remove_appmenus` (`:86-110`, note that its legacy fallback `guivm.run_for_stdio("qvm-appmenus --remove --quiet -- " + vm_name)` also forwards unvalidated `menu-remove-pending-for` tokens) and `qubes.RemoveAppMenusFor` (`:3-15`, passes `"$1"` directly to `qvm-appmenus --remove --quiet --`).
  - `qubesidx.py query --tree r44 -k 8 'shutil.rmtree os.path.join unvalidated vm name path traversal'`: checked `qubes-core-admin/qubes/vm/qubesvm.py:remove_from_disk` (`:2693-2720`, uses validated `self.dir_path`) and `remove_logs` (`:2722-2762`, matches regex against `os.scandir` non-symlink files), `qubes-core-admin/qubes/storage/reflink.py:_remove_empty_dir` (`:480-491`, `os.rmdir` only). No unfixed cross-repo variant found outside `qubesappmenus`/`qubesappmenusext`.
- **Confidence:** `medium` — the destructive `..`/`.` traversal and silent `FileNotFoundError` swallow are confirmed with high confidence, while confidence as a default-configuration cross-boundary security issue is medium because `qubes.RemoveAppMenusFor` / `menu-remove-pending-for` are not directly guest-reachable under Qubes defaults.

## LEAD Q44-G-0161-03 | qubes-desktop-linux-common/qubesappmenus/__init__.py:368 | Guest-controlled `.desktop` basename near `NAME_MAX` causes uncaught `OSError(ENAMETOOLONG)` in dom0/GuiVM via `qubes.SyncAppMenus`

- **Trust boundary & call chain:** `guest -> dom0` / `guest -> GuiVM` under Qubes OS defaults.
  - `qubes-core-admin/qubes-rpc-policy/90-default.policy:64` (`qubes.SyncAppMenus * @anyvm dom0 allow`) -> `qubesappmenus/qubes.SyncAppMenus` -> `qubesappmenus/receive.py:415-422` (`main` -> `process_appmenus_templates` `:322`) -> `qubesappmenus/__init__.py:724` (`appmenus_update`) -> `:320` (`appmenus_create`) -> `:366-376` (`_appmenus_create_onedir`) -> `:229-242` (`desktop_name`) -> `:175` (`write_desktop_file`). Also reachable on bulk maintenance via `main` (`:877-880`).
- **Attacker control & vulnerable code:** Any VM can send `.desktop` entries over `qubes.SyncAppMenus`. `receive.py` allows lines up to `appmenus_line_size = 1024` and creates `apps.templates/<appmenu_name>.desktop` (succeeding for any `len(appmenu_name) <= 247`, i.e., basename <= 255 bytes = Linux `NAME_MAX`). `_appmenus_create_onedir` then passes that basename to `desktop_name()`, which prepends `org.qubes-os.vm.<vm_name_escape(vm.name)>.` (18–83 bytes), pushing the resulting filename past 255 bytes without checking `NAME_MAX` or catching `OSError`:
  ```python
  # qubes-desktop-linux-common/qubesappmenus/__init__.py:229-242
      def desktop_name(self, vm, appmenu_basename: str, dispvm=False):
          assert appmenu_basename.endswith('.desktop')
          if dispvm:
              prefix = self.qubes_dispvm_desktop
          else:
              prefix = self.qubes_vm_desktop
          return '.'.join((prefix, vm_name_escape(str(vm)), appmenu_basename))
  ```
  ```python
  # qubes-desktop-linux-common/qubesappmenus/__init__.py:366-376
          for appmenu in appmenus:
              appmenu_basename = os.path.basename(appmenu)
              fname = os.path.join(appmenus_dir,
                                   self.desktop_name(vm, appmenu_basename,
                                                     dispvm=dispvm))
              try:
                  if self.write_desktop_file(vm, appmenu, fname, dispvm):
                      changed_appmenus.append(fname)
              except DispvmNotSupportedError:
                  ...
  ```
  `write_desktop_file()` (`:171-176`) calls `os.path.exists(destination_path)` (returns `False` on `ENAMETOOLONG`) and `open(destination_path, "w")`, raising uncaught `OSError: [Errno 36] File name too long`. Because `main()` (`:842-880`) iterates `for vm in domains:` with no per-VM exception handling, a single offending VM persistently aborts `qvm-appmenus --update --all` and `--create --all` before processing subsequent qubes, and breaks every subsequent `qubes.UpdateAppMenusFor` for that VM (and child-VM updates in `appmenus_update:726` if `vm` is a TemplateVM).
- **Preconditions & unverified assumptions:** Works under default Qubes OS policy (`qubes.SyncAppMenus * @anyvm dom0 allow`) from any StandaloneVM or any VM with `menu-items` unset (recall `appmenus_init:613-641` does not set `menu-items` on StandaloneVMs). Standard template-based AppVMs inherit `menu-items` from their template's `default-menu-items` and filter `appmenus` at line 361, so they do not hit this unless `menu-items` is unset or includes the long name. Impact is menu-update denial of service (no code execution).
- **Decisive verification observation:** Syncing a single valid desktop entry whose basename is 248 bytes (240 chars + `.desktop`) from a StandaloneVM (without `menu-items`) into `apps.templates/` and running `qvm-appmenus --update --all` raises uncaught `OSError(ENAMETOOLONG)` in `write_desktop_file` and aborts before updating subsequent qubes in the loop.
- **Duplicate check (`history.tsv` & `ref/tracker`):** **New** — not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **`r43` check:** Same vulnerable code in `r43` at `desktop_name` (`:229-242`), `_appmenus_create_onedir` (`:366-376`), and `main` (`:850-855`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenus/__init__.py:Appmenus.desktop_name -k 8`: checked `settings_name` (`:244-252`, fixed length bounded by 31-char VM name -> <= 96 bytes, safe) and `_directory_path` (`:478-483`, fixed length <= 96 bytes, safe).
  - `qubesidx.py query --tree r44 -k 8 'subprocess check_call unbounded filename list xdg-desktop-menu ARG_MAX'`: checked `receive.py:<module-top>` (`:37-111`, enforces `appmenus_line_size = 1024` rather than bounding `appmenu_name` below `NAME_MAX - max_prefix_len`) and `qubes-core-agent-linux/qubesagent/xdg.py:launch` (`:83-145`, guest-side launcher).
- **Confidence:** `high` — direct default-policy `guest -> dom0` path and deterministic `NAME_MAX` overflow verified directly from `receive.py` and `__init__.py`.

## LEAD Q44-G-0161-04 | qubes-desktop-linux-common/qubesappmenus/__init__.py:428 | Unbatched `xdg-desktop-menu` argv from `qubes.SyncAppMenus` triggers uncaught `OSError(E2BIG)` (breaking VM removal) and dom0 CPU/menu exhaustion

- **Trust boundary & call chain:** `guest -> dom0` / `guest -> GuiVM` under Qubes OS defaults.
  - `qubes-core-admin/qubes-rpc-policy/90-default.policy:64` (`qubes.SyncAppMenus * @anyvm dom0 allow`) -> `receive.py:130-160,322,422` (`appmenus_line_count = 100000`) -> `qubesappmenus/__init__.py:724` (`appmenus_update`) -> `:320` (`appmenus_create`) -> `:428-454` (`_appmenus_create_onedir`), and on subsequent VM removal `qubesappmenusext/__init__.py:151-156` (`remove_from_disk`) -> `qubes.RemoveAppMenusFor` -> `qubesappmenus/__init__.py:850` (`main`) -> `:500` (`appmenus_remove`) -> `:273-292` (`_do_remove_appmenus`).
- **Attacker control & vulnerable code:** In a single `qubes.SyncAppMenus` call, an untrusted VM can send up to 99,999 one-line entries (`a1.desktop:Name=a` .. `a99999.desktop:Name=a`), creating 99,999 files in `apps.templates/`. For any VM without `menu-items` (e.g., a StandaloneVM), `_appmenus_create_onedir` creates all corresponding `.desktop` files in `apps/` and passes every full path in a single unbatched `subprocess.check_call` to `xdg-desktop-menu install`, catching only `subprocess.CalledProcessError` (not `OSError`). `_do_remove_appmenus` has the exact same unbatched call and narrow exception handler for `xdg-desktop-menu uninstall`:
  ```python
  # qubes-desktop-linux-common/qubesappmenus/__init__.py:273-284
                  appmenus_to_remove_fnames = [os.path.join(appmenus_dir, x)
                                               for x in bad_menus]
                  try:
                      desktop_menu_cmd = ['xdg-desktop-menu', 'uninstall']
                      if not refresh_cache:
                          desktop_menu_cmd.append('--noupdate')
                      desktop_menu_cmd.extend(appmenus_to_remove_fnames)
                      desktop_menu_env = os.environ.copy()
                      desktop_menu_env['LC_COLLATE'] = 'C'
                      subprocess.check_call(desktop_menu_cmd,
                                            env=desktop_menu_env)
                  except subprocess.CalledProcessError:
  ```
  ```python
  # qubes-desktop-linux-common/qubesappmenus/__init__.py:432-454
                  desktop_menu_cmd = ['xdg-desktop-menu', 'install']
                  ...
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
  Two failure modes follow:
  1. **Uncaught `E2BIG` blocking bulk updates and VM cleanup:** At ~90 bytes per full path, ~25,000+ entries exceed Linux `ARG_MAX` (2,097,152 bytes via `getconf ARG_MAX`), raising uncaught `OSError: [Errno 7] Argument list too long` in `_appmenus_create_onedir:449` (aborting `qvm-appmenus --update --all`). When the user later removes the VM (`qvm-remove` -> `qubes.RemoveAppMenusFor`), `_do_remove_appmenus:281` raises uncaught `OSError(E2BIG)` **before `shutil.rmtree(appmenus_dir)` (`:502`), `_remove_menu_files(vm)` (`:504`), and `shutil.rmtree(basedir/vm)` (`:855`)**, permanently leaving the tens of thousands of files in dom0 and breaking `qvm-appmenus --remove --all`.
  2. **Dom0/GuiVM CPU and desktop-menu exhaustion (below `ARG_MAX`):** Sending ~10,000–20,000 entries stays under `ARG_MAX` and invokes `/usr/bin/xdg-desktop-menu install`, whose POSIX shell loop (`update_submenu` and install loop) executes an `O(N^2)` per-entry `basename` + `grep` over the growing `$tmpfile` plus `cp` and `awk` (tens of thousands of dom0 subprocess forks) and registers all entries into `~/.local/share/applications/` and `~/.config/menus/applications-merged/`, stalling dom0 CPU and desktop menus; with no concurrency lock or rate limit, a guest can invoke concurrent `qubes.SyncAppMenus` calls.
- **Preconditions & unverified assumptions:** Default Qubes OS policy (`qubes.SyncAppMenus * @anyvm dom0 allow`). Triggers from any StandaloneVM or VM with `menu-items` unset. Standard template-based AppVMs with `menu-items` set filter entries in `_appmenus_create_onedir:361` (though `receive.py` still creates the files in `apps.templates/`). Exact `ARG_MAX` threshold varies slightly with `RLIMIT_STACK` and environment size.
- **Decisive verification observation:** With ~25,000 synthetic `.desktop` files in a StandaloneVM's `apps.templates/`, `appmenus_create(vm)` raises uncaught `OSError(E2BIG)` in `subprocess.check_call`, and subsequent `appmenus_remove(vm)` raises uncaught `OSError(E2BIG)` in `_do_remove_appmenus` while leaving `appmenus_dir` and `basedir/vm` undeleted on disk.
- **Duplicate check (`history.tsv` & `ref/tracker`):** **New** — not present in `/srv/lanes/qubeswave/history.tsv` or `/srv/lanes/qubeswave/ref/tracker/`.
- **`r43` check:** Same vulnerable code in `r43` at `_do_remove_appmenus` (`:273-292`) and `_appmenus_create_onedir` (`:428-454`).
- **Cross-repo variant check (`qubesidx.py`):**
  - `qubesidx.py similar r44:qubes-desktop-linux-common/qubesappmenus/__init__.py:Appmenus._appmenus_create_onedir -k 8` and `Appmenus._do_remove_appmenus -k 8`: checked `receive.py:process_appmenus_templates` (`:285-373`, no cap on entry count below `appmenus_line_count = 100000` and does not prune `apps.tempicons`) and `appmenus_remove` (`:485-509`, calls `_do_remove_appmenus` before `rmtree`).
  - `qubesidx.py query --tree r44 -k 8 'subprocess check_call unbounded filename list xdg-desktop-menu ARG_MAX'`: checked `qubes-core-qrexec/qrexec/client.py:call` (`:36-54`, fixed short argv), `qubes-core-agent-linux/qubes-rpc/qubes-open` (`:3-26`, single file arg), and `qubes-core-agent-linux/qubes-rpc/qfile-agent.c:main` (`:69-123`, guest-side sender). No other unbatched guest-controlled `xdg-desktop-menu` wrapper found.
- **Confidence:** `high` — default-policy `guest -> dom0` reachability, Linux `ARG_MAX` (2,097,152 bytes), unbatched `subprocess.check_call` with `CalledProcessError`-only catch, and `/usr/bin/xdg-desktop-menu`'s `O(N^2)` shell loop are all directly confirmed.
