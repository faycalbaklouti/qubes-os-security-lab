# Bug-Class Checklist — Chunk Q44-G-0161

Target: `qubes-desktop-linux-common/qubesappmenus/__init__.py:1-894` (`r44`, 34 functions; compared against `r43`).

## a. C Memory & Integer Safety
- Checked `qubesappmenus/__init__.py:1-894`: pure Python 3 module; zero C extensions, zero `ctypes`, zero pointer arithmetic or manual buffer management.
- Checked native-code boundary called from this chunk: `qubesimgconverter.tint(src_icon, dst_icon, vm.label.color)` (`__init__.py:578` -> `qubes-linux-utils/imgconverter/qubesimgconverter/__init__.py:331-336`), which uses Pillow (`PIL.Image.open`) and NumPy (`uint8`/`uint32` arithmetic without division by zero due to `numpy.maximum((255 - c) * c2d, 1)`). Source PNGs from guests are already re-encoded by GraphicsMagick from validated raw RGBA streams in `receive.py:339-346` (`ICON_MAXSIZE = 2048`).
- Finding: No C memory or integer safety defects in this chunk.

## b. Shared Memory & Double-Fetch / Concurrency TOCTOU
- Checked `qubesappmenus/__init__.py:1-894`: no vchan, Xen grant rings, X11 SHM, or XenStore reads.
- Checked filesystem TOCTOU and concurrent `qubes.SyncAppMenus` execution (`write_desktop_file:171-176`, `_appmenus_create_onedir:357-452`, `appicons_create:570-583`, `appmenus_update:718-739`): no per-VM lock (`flock`) guards concurrent `qubes.SyncAppMenus` runs for the same VM, so a VM calling `qubes.SyncAppMenus` concurrently can race its own `apps.templates` / `apps` updates (e.g., `FileNotFoundError` in `write_desktop_file` or `CalledProcessError` in `xdg-desktop-menu`), affecting only that VM's own menu state (not cross-VM or privilege escalation).
- Checked `appicons_create:556-560` and `576-578`: `os.path.exists` -> `os.unlink`/`os.makedirs` and `getmtime` -> `tint` operate inside the dom0/GuiVM user's private `$XDG_DATA_HOME/qubes-appmenus/<vm>` directory; guests cannot place symlinks there (`receive.py` only writes regular files).
- Finding: No cross-boundary shared-memory or double-fetch defect.

## c. Path, Filename & Filesystem Safety
- Checked `templates_dirs:79-93`, `template_icons_dirs:95-103`, `whitelist_path:123-126`, `_directory_path:478-483`, `appmenus_init:595-667`: all operate on `QubesVM` objects whose names satisfy `qubes.vm.validate_name` (`\A[a-zA-Z][a-zA-Z0-9_.-]*\Z`, len <= 31); `get_available_filenames:179-192` and `appmenus_init:656-667` enumerate via `os.listdir` (single path components, no `/`).
- Checked `template_for_file:105-111` and `appicons_create:547-578`: **DEFECT (LEAD Q44-G-0161-01, duplicate of `#11324` / open PR `#84`)** — `vm.features['menu-items']` entries are not checked for `/` or `..` before `template_for_file(srcdirs, icon)` (`os.path.join(tpl_dir, name)`) and `dst_icon = os.path.join(dstdir, icon)`, letting absolute or `../../` paths re-tint existing PNGs outside `icons_dir(vm)` in place (and `../` copy into sibling directories).
- Checked `main:847-857`, `appmenus_remove:485-509`, `appicons_remove:585-593`, `appmenus_dir:113-116`, `icons_dir:118-121`: **DEFECT (LEAD Q44-G-0161-02)** — when `--remove` is used, `main()` skips `args.app.domains[vm]` lookup and passes raw unvalidated `str(vm)` to `appmenus_remove(vm)`, `appicons_remove(vm)`, and `shutil.rmtree(os.path.join(basedir, str(vm)))` with `except FileNotFoundError: pass`. Because `..` and `.` are valid qrexec service arguments (`RPCNAME_ALLOWED_CHARSET`), `vm=".."` recursively wipes all of `~/.local/share` and silently swallows the final `FileNotFoundError` (exiting 0), `vm="."` wipes all qubes' appmenus under `basedir`, and `/` paths (CLI/legacy) wipe arbitrary user-writable directories.
- Checked `_remove_menu_files:511-532` (added in `r44`): prepends `'user-' + prefix + '-'` (or escaped) before `vm_name` prior to `os.path.join(menus_dir, ...)`. Verified in Python that `..`, `../victim`, `/../../victim`, and `a/../../victim` cannot escape `menus_dir` (raise `FileNotFoundError`, suppressed).
- Checked `desktop_name:229-242` and `_appmenus_create_onedir:366-376`: **DEFECT (LEAD Q44-G-0161-03)** — guest-controlled `.desktop` basenames up to 255 bytes accepted by `receive.py` exceed `NAME_MAX` (255 bytes) once `desktop_name()` prepends `org.qubes-os.(vm|dispvm).<escaped_vm>.` (18–83 bytes), causing uncaught `OSError(ENAMETOOLONG)` in `write_desktop_file:175`.

## d. Protocol Framing & Escaping
- Checked `vm_name_escape:45-49`: replaces `_ -> _u`, `- -> _d`, `. -> _p` in order with leading `_`; injective over `[a-zA-Z0-9_.-]*`, eliminating cross-VM filename collisions in `desktop_name`, `settings_name`, and `_directory_path`.
- Checked `write_desktop_file:141-177`: replaces `\nExec=`, `\nX-Qubes-DispvmExec=`, `\nName=%VMNAME%`, `%VMNAME%`, `%VMDIR%`, `%XDGICON%`. Traced `receive.py:66-73` (`fields_regexp`): `Name`, `GenericName`, `Comment`, `StartupWMClass`, `Icon`, `Categories`, `Exec`, and `appmenu_name` all forbid `\n`, `\r`, `%`, and `|` (and all except legacy `Exec` forbid `=`), preventing desktop-entry key/placeholder injection or `--get-available --file-field` delimiter (`|`) smuggling (`main:886-890`).
- Checked `/usr/bin/xdg-desktop-menu` interaction (`_do_remove_appmenus:273-282`, `_appmenus_create_onedir:432-452`): `appmenu_name` is constrained by `receive.py` to `[a-zA-Z0-9._-]+`, preventing shell metacharacter injection into `xdg-desktop-menu`'s `eval 'cp $desktop_file $x/$basefile'`. Dots in `appmenu_name` act as regex wildcards in `xdg-desktop-menu`'s unescaped `grep '^'$basefile'$'`, affecting only the sender VM's own `.menu` file. (Note outside this chunk: `receive.py` legacy `appmenus-legacy` `Exec` regex allows `=`, which can match `xdg-desktop-menu`'s unanchored `make_lazy_default` `awk /MimeType=/` when `appmenus-legacy` is enabled.)

## e. Command & Option Injection (Shell / C / Python)
- Checked every subprocess invocation in `qubesappmenus/__init__.py`:
  - `_do_remove_appmenus:276-282`: `subprocess.check_call(['xdg-desktop-menu', 'uninstall', ...], env=desktop_menu_env)` — list argv, `shell=False`; all file arguments are absolute paths under `appmenus_dir` so leading `-` option injection is prevented.
  - `_appmenus_create_onedir:432-451`: `subprocess.check_call(['xdg-desktop-menu', 'install', ...], env=desktop_menu_env)` — list argv, `shell=False`; absolute paths prevent option injection.
  - `_appmenus_create_onedir:456-459`, `appmenus_remove:506-509`, `appmenus_update:737-739`: `subprocess.call(['kbuildsycoca' + os.environ.get('KDE_SESSION_VERSION', '4')])` — uses local trusted dom0/GuiVM `os.environ` only.
  - `appmenus_update:736`: `subprocess.call(['xdg-desktop-menu', 'forceupdate'])` — fixed list argv.
- Checked RPC wrappers (`qubes.UpdateAppMenusFor`, `qubes.RemoveAppMenusFor`): both pass `-- "$1"` to `qvm-appmenus`, blocking CLI flag injection from the qrexec argument.
- Finding: No shell or CLI option injection in `qubesappmenus/__init__.py`.

## f. Policy, Authorization & State Machine
- Checked default qrexec policies (`qubes-core-admin/qubes-rpc-policy/90-default.policy:64`, `qubes-desktop-linux-common/qubesappmenus/qubes.SyncAppMenus.policy:6`): `qubes.SyncAppMenus` is `allow` for `@anyvm -> dom0`, giving any untrusted qube direct reachability into `receive.main` -> `Appmenus.appmenus_update` -> `appicons_create` / `appmenus_create` / `_appmenus_create_onedir`.
- Checked `qubes.UpdateAppMenusFor` and `qubes.RemoveAppMenusFor`: no default `@anyvm -> dom0` policy exists; invoked from dom0 `qubesd` (`qubesappmenusext/__init__.py`) to dom0/GuiVM, including from `menu-remove-pending-for` in `on_domain_start` (`qubesappmenusext/__init__.py:246-251`).
- Checked `qubes.FeaturesRequest` (`qubes-core-admin/qubes/ext/core_features.py`): does not accept `menu-items`, `default-menu-items`, `appmenus-dispvm`, `appmenus-legacy`, or `menu-remove-pending-for` from guests.
- Checked `appmenus_create:305-308` and `appicons_create:542-545`: skip `internal` VMs and `auto_cleanup` DispVMs; `templates_dirs:79-93` scopes VM-local overrides to `vm` itself (and its child VMs if `vm` is a template).
- Checked `appmenus_init:613-641`: for StandaloneVMs (`src is None`), `menu-items` is NOT set, so `_appmenus_create_onedir` and `appicons_create` process every guest-synced `.desktop`/`.png` entry without whitelist filtering.

## g. Network & Firewall
- Not applicable: `qubesappmenus/__init__.py` is a local dom0/GuiVM desktop menu and icon manager with no network sockets, interfaces, routing, or nftables/iptables rules.

## h. Error Paths & Resource Exhaustion
- **DEFECT (LEAD Q44-G-0161-04)**: `_appmenus_create_onedir:432-454` and `_do_remove_appmenus:273-292` pass all `.desktop` paths in a single unbatched `xdg-desktop-menu` `subprocess.check_call` and catch only `subprocess.CalledProcessError`, not `OSError`. Because `receive.py` allows up to `appmenus_line_count = 100000` (creating up to 99,999 `.desktop` files via `@anyvm -> dom0` `qubes.SyncAppMenus`), a VM without `menu-items` (e.g., StandaloneVM) can:
  1. Exceed Linux `ARG_MAX` (2 MiB) with ~25,000+ entries, causing uncaught `OSError(E2BIG)` in both `_appmenus_create_onedir` and `_do_remove_appmenus` — permanently blocking `appmenus_remove` before `shutil.rmtree(appmenus_dir)`/`:502` and `shutil.rmtree(basedir/vm)`/`:855`, leaving tens of thousands of files orphaned and breaking `qvm-appmenus --remove --all` / `--update --all`.
  2. Stay just under `ARG_MAX` (~10,000–20,000 entries) to trigger `xdg-desktop-menu`'s `O(N^2)` shell/grep loop (tens of thousands of dom0 forks) and flood `~/.local/share/applications/` and desktop menus.
- **DEFECT (LEAD Q44-G-0161-03)**: `main:842-880` has no per-VM exception isolation on `--all`, so one VM triggering uncaught `OSError(ENAMETOOLONG)` or `OSError(E2BIG)` aborts `--update --all`, `--create --all`, or `--remove --all` for all remaining qubes.
- Non-security functional bugs observed (not security leads):
  - `DispvmNotSupportedError.__init__:54-58`: `super().__init__(msg)` is nested inside `if msg is None:`.
  - `get_available_filenames:182-184`: `templates_dirs` is a generator expression, so `if not templates_dirs:` is always False.
  - `_appmenus_create_onedir:372-380`: entries raising `DispvmNotSupportedError` are unlinked but remain in `target_appmenus`, causing `xdg-desktop-menu install` to fail when `force=True`.
  - `appicons_create:562-570`: an empty legacy whitelist file (`whitelist == []`) is falsy and falls back to installing all icons, inconsistent with `_appmenus_create_onedir:362-364`.

## i. Historical QSB & Duplicate Check
- Searched `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/qubes-secpack/QSBs/`, and `/srv/lanes/qubeswave/ref/tracker/`:
  - No QSBs reference `qubesappmenus` or `qubes-desktop-linux-common`.
  - **Duplicate match for LEAD-01 (`appicons_create` / `template_for_file` path traversal)**: tracked in `ADV:21-LOW-dom0-appicons-path-traversal`, `ADV:03-LOW-qubes-mcp-menu-items-dom0-png-retint`, closed issue `QubesOS/qubes-issues#11324`, and open PR `QubesOS/qubes-desktop-linux-common#84` (still unmerged/unfixed in both `r44` and `r43`).
  - Related non-security PR `QubesOS/qubes-desktop-linux-common#83` (skip updates for `auto_cleanup` DispVMs) touches `qubesappmenusext/__init__.py`, not our leads.
  - **New (no prior record in `history.tsv` or `ref/tracker`)**: LEAD-02 (`main` `--remove` / `appmenus_remove` / `appicons_remove` unvalidated VM-name traversal to `shutil.rmtree`), LEAD-03 (`desktop_name` / `_appmenus_create_onedir` `NAME_MAX` `ENAMETOOLONG` via `qubes.SyncAppMenus`), and LEAD-04 (`_appmenus_create_onedir` / `_do_remove_appmenus` unbatched `xdg-desktop-menu` `E2BIG` / CPU exhaustion via `qubes.SyncAppMenus`).
- Checked `r43` vs `r44` diff: `r44` added `_remove_menu_files()` (`:511-532`, verified clean) and deprecated `--i-understand-format-is-unstable`; all four leads exist identically in `r43`.
