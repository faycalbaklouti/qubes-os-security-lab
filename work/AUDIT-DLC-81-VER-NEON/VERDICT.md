# Cross-Family Verification Verdict: Astra-Only Findings on `QubesOS/qubes-desktop-linux-common#81`

All five Astra-only findings from `R/AUDIT-DLC-81-VER-ASTRA/VERDICT.md` against `QubesOS/qubes-desktop-linux-common#81` head `496945d1ce` (base `992d022cd3`) are **CONFIRMED** by independent code inspection and fresh scratch reproduction on Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`). None is a false positive.

## Summary Table

| ID | Tag | Verdict | Core Conclusion |
|---|---|---|---|
| `B2` | `[bug:mid]` | **CONFIRMED** | `source_dir(vm)` reads `vm.app.local_name`, which `qubes.app.Qubes` does not define; breaks `templates_dirs` / `template_icons_dirs` for server-side VM objects used in `qubesappmenus/tests_integ.py:166-198`. |
| `N3` | `[bug:mid]` | **CONFIRMED** | `prepare_store` creates the destination directory before `migrate_templates`; an `OSError` during copy leaves an empty or partial directory (and unfixed mode `0o755`), skips migration on subsequent loads, and hides intact legacy files. |
| `N10` | `[bug:low]` | **CONFIRMED** | RPM runs new `%post` before erasing old-only files; `for i in /usr/share/qubes/icons/*.png` immediately reinstalls all 19 icons that `%post` just uninstalled, and `rpm -e` leaves all 19 orphaned. |
| `N11` | `[bug:low]` | **CONFIRMED** | Direct CLI `--export-templates` with multiple VMs (or `--all`) concatenates separate tar streams; both `extract_templates` and `tar -tf -` read only the first archive. RPC service passes one VM only. |
| `N12` | `[bug:low]` | **CONFIRMED** | `doc/tools/qvm-appmenus.rst:56` promises an icon file path, but `get_available(..., fields=['Icon'])` returns literal `%XDGICON%` for entries without a custom icon (including `qubes-start.desktop`). Existing `qubes-manager` tolerates this via `path.exists()`. |

---

## Per-Item Verification

### 1. `B2` (`[bug:mid]`) — **CONFIRMED**

* **Code checked:** `qubesappmenus/__init__.py:96-107, 140-164`; `qubesappmenus/tests_integ.py:41-59, 166-199`; `qubesappmenus/tests.py:73-78`; `setup.py:29-32`; `qubes-core-admin` at `f4313e56` (`qubes/tests/extra.py:180-187`, `qubes/tests/__init__.py:943`, `qubes/app.py:1063`).
* **Analysis:**
  * `qubes-core-admin` (`f4313e56`) contains zero references to `local_name` anywhere in the repository (`qubes.app.Qubes` has no `local_name` attribute).
  * `setup.py:29-32` registers `qubesappmenus_integ = qubesappmenus.tests_integ:list_tests` under the `qubes.tests.extra` entry point. `TC_10_AppmenusIntegration` subclasses `qubes.tests.extra.ExtraTestCase` -> `qubes.tests.SystemTestCase`, whose `setUp()` creates `self.app = qubes.Qubes(XMLPATH)` (server-side).
  * `test_003_created_template_empty` (`tests_integ.py:166-173`) and `test_004_created_template_from_other` (`tests_integ.py:175-199`) pass server-side `qubes.vm.templatevm.TemplateVM` objects (`tpl` and `self.app.default_template`) to `self.appmenus.templates_dirs(...)` and `self.appmenus.template_icons_dirs(...)`.
  * PR #81 (`824d732`) replaced `os.path.join(basedir, vm.name, ...)` in both helpers (`__init__.py:147, 159`) with `os.path.join(self.source_dir(vm), ...)`, where `source_dir` (`:100`) unconditionally evaluates `if vm.app.local_name == 'dom0':`.
  * Unit tests missed this because PR #81 added `local_name = 'dom0'` to `TestApp` (`qubesappmenus/tests.py:75`).
* **Independent reproduction (clean `git archive` exports + `qubes-core-admin` `f4313e56`, mocking `qubes.storage.Storage` only):**
  * Base `992d022cd3`:
    * `vm type: <class 'qubes.vm.templatevm.TemplateVM'> app type: <class 'qubes.app.Qubes'>`
    * `klass: TemplateVM has local_name: False`
    * `templates_dirs OK -> ['/root/.local/share/qubes-appmenus/test-tpl/apps.templates']`
    * `template_icons_dirs OK -> ['/root/.local/share/qubes-appmenus/test-tpl/apps.tempicons']`
  * PR #81 head `496945d1ce`:
    * `templates_dirs RAISED: AttributeError 'Qubes' object has no attribute 'local_name'`
    * `template_icons_dirs RAISED: AttributeError 'Qubes' object has no attribute 'local_name'`
* **Scope notes:** Ordinary CLI invocations (`qvm-appmenus`) use client-side `qubesadmin.Qubes`, which defines `local_name`. `appmenus_update` (`__init__.py:796`) already accessed `vm.app.local_name` on base. The PR #81 regression specifically affects `templates_dirs` and `template_icons_dirs` (whose docstring explicitly names `qubes.vm.qubesvm.QubesVM`) and breaks `TC_10_AppmenusIntegration.test_003_created_template_empty` and `test_004_created_template_from_other` (lines 166-198, extending slightly past Astra's `166-183` citation for the `default_template` calls).

### 2. `N3` (`[bug:mid]`) — **CONFIRMED**

* **Code checked:** `qubesappmenusext/__init__.py:71-113`; `qubesappmenus/__init__.py:96-107`.
* **Analysis:**
  * `prepare_store(self, vm)` executes `os.mkdir(path)` (line 87) before `self.migrate_templates(...)` (line 88) and `os.chown`/`os.chmod` (lines 90-91), catching `OSError` at line 92 without removing or rolling back the newly created directory.
  * On any `OSError` inside `migrate_templates` (for example `ENOSPC`, `EIO`, permission error, or a file unlinked between `os.listdir` and `shutil.copyfile`), or an interruption mid-copy:
    1. Immediately after the failed call, `path` exists on disk empty (or partially copied) with unadjusted default permissions (`0o755` / `root:root` rather than `0o2775` / `:qubes`).
    2. On the next `domain-load`, `if not os.path.isdir(path):` (line 86) is `False`, so `migrate_templates` is skipped permanently (only `chown`/`chmod` run).
    3. `Appmenus.source_dir(vm)` (`qubesappmenus/__init__.py:100-104`) switches to `store` as soon as `os.path.isdir(os.path.join(store, 'apps.templates'))` is `True`, hiding the intact legacy files under `~/.local/share/qubes-appmenus/<vm>/`.
* **Independent reproduction (PR #81 head `496945d1ce`):**
  * Case A (first-file copy `OSError` in `apps.templates`):
    * After failure: `dest_exists=True mode=0o755 files=[]`
    * After fault-free retry `on_domain_load`: `source_dir=.../qubes/appvms/work old_exists=True mode=0o2775 available=[]`
  * Case B (partial copy: 2nd of 2 files fails):
    * After retry: `old=['a.desktop', 'b.desktop'] available=['b.desktop']` (`a.desktop` permanently hidden)
  * Case C (`apps.templates` succeeds, `apps.tempicons` fails):
    * After retry: `new_icons=[] old_icon_exists=True`, while `template_icons_dirs(vm)` points only to the empty `store/apps.tempicons`, hiding the intact legacy icon.
* **Scope notes:** Triggering requires an `OSError` or process interruption during initial migration (fault-injected in offline tests, not an observed disk failure), which Astra already noted in `REVIEW.md`. The staging defect is newly introduced by PR #81.

### 3. `N10` (`[bug:low]`) — **CONFIRMED**

* **Code checked:** `rpm_spec/desktop-linux-common.spec.in:73-100`; `icons/` on `992d022cd3` (20 PNGs) vs `496945d1ce` (1 PNG: `qubes.png`); commit `496945d`; `debian/` (no `postinst` icon scriptlet); `qubes-artwork` (`d916574`, ships `icons/scalable/apps/dispvm-*.svg`).
* **Analysis:**
  * In an RPM upgrade (`rpm -U` / `dnf upgrade`), RPM installs the new package's files and executes the new package's `%post` (`$1 == 2`) **before** deleting files exclusive to the old package.
  * In `rpm_spec/desktop-linux-common.spec.in:73-87`, the new `%post` uninstalls all 19 dropped icons under `if [ "$1" -gt 1 ]` (lines 74-83), then immediately runs `for i in /usr/share/qubes/icons/*.png ; do xdg-icon-resource install --noupdate --novendor --size 48 $i ; done` (lines 84-86). Because all 19 old PNGs are still in `/usr/share/qubes/icons/` during `%post`, the wildcard reinstalls every one of them into `/usr/share/icons/hicolor/48x48/apps/`.
  * RPM then removes the 19 old PNGs from `/usr/share/qubes/icons/`, leaving them orphaned in `hicolor/48x48/apps/`. Because `%preun` (lines 91-100) also globs `/usr/share/qubes/icons/*.png`, even `rpm -e` leaves all 19 PNGs behind.
* **Independent reproduction (fresh RPMs built with verbatim `%post`/`%preun` from `992d022cd3` and `496945d1ce`, `RPM 4.18.2`, `xdg-icon-resource 1.1.3`, chroot with `/etc/passwd` so `xdg-icon-resource` runs in system mode):**
  * Install v1 (`992d022cd3`): `/usr/share/qubes/icons/` = 20 PNGs; `hicolor/48x48/apps/` = 20 PNGs.
  * Upgrade v1 -> v2 (`496945d1ce`): `/usr/share/qubes/icons/` = `qubes.png` only (1 PNG); `hicolor/48x48/apps/` = **20 PNGs** (all 19 dropped icons remain: `black`, `blue`, `gray`, `green`, `orange`, `purple`, `red`, `yellow`, `dispvm-*`, `dom0-update-avail`, `netvm`, `template`).
  * Erase v2 (`rpm -e`): `hicolor/48x48/apps/` = **19 orphaned PNGs** (`qubes.png` removed, all 19 obsolete icons left behind).
  * Second upgrade v2 -> v3 (`496945d1ce`): `hicolor/48x48/apps/` = `qubes.png` only (proving the `xdg-icon-resource uninstall` loop itself works once old PNGs are gone; the defect specifically defeats cleanup on the upgrade that drops them).
* **Scope notes:** RPM-specific (Debian packaging has no `postinst` running `xdg-icon-resource`). Tested with minimal icon-only RPMs containing the exact PNG payloads and verbatim scriptlets, not a full Fedora dom0 transaction.

### 4. `N11` (`[bug:low]`) — **CONFIRMED**

* **Code checked:** `qubesappmenus/__init__.py:849-852, 880-900, 971-979, 1001-1009`; `qubesappmenus/qubes.GetAppMenuTemplates:1-15`; `doc/tools/qvm-appmenus.rst:58-59`.
* **Analysis:**
  * `main()` iterates over `domains` (`args.domains` or `args.app.domains` via `--all`) and writes a complete tar archive (each ending in 1024 zero-byte EOF blocks from `tarfile.open(..., mode='w')`) to `sys.stdout.buffer` for each VM.
  * `extract_templates()` (`tarfile.open(fileobj=stream, mode='r|')`) and standard `tar -tf -` stop at the first archive's end-of-archive marker and silently drop every subsequent VM's archive.
  * Two adjacent CLI validation gaps share the same loop: combining `--export-templates` with another stdout-writing flag (e.g. `--get-available`) appends plain text after the binary tar archive, and `--export-templates dom0` skips the loop body, exits 0 with 0 bytes, and fails `extract_templates` with `tarfile.ReadError: empty file`.
* **Independent reproduction (PR #81 head `496945d1ce`):**
  * `main(['--force-root', '--export-templates', 'work', 'home'], app=app)`: wrote 20,480 bytes; `extract_templates` extracted `['work.desktop']`; `tar -tf -` listed `['apps.templates/work.desktop']`; `tar -itf -` listed `['apps.templates/work.desktop', 'apps.templates/home.desktop']`.
  * `main(['--force-root', '--export-templates', '--all'], app=app)`: same result (20,480 bytes; `extract_templates` and `tar -tf -` read only `work.desktop`).
  * `main(['--force-root', '--export-templates', '--get-available', 'work'], app=app)`: 10,260 bytes ending in `b'...work.desktop - work\n'`.
  * `main(['--force-root', '--export-templates', 'dom0'], app=app)`: 0 bytes, exit 0; `extract_templates` raised `ReadError: empty file`.
* **Scope notes:** Affects direct CLI invocation only. The qrexec service wrapper `qubesappmenus/qubes.GetAppMenuTemplates:11,14` passes a single quoted `"$1"` and `fetch_templates` (`__init__.py:119`) requests one VM per call.

### 5. `N12` (`[bug:low]`) — **CONFIRMED**

* **Code checked:** `doc/tools/qvm-appmenus.rst:55-56`; `qubesappmenus/receive.py:236-241, 347-354`; `qubesappmenus/qubes-start.desktop.template:1-10`; `qubesappmenus/__init__.py:284-295`; `qubes-manager/qubesmanager/appmenu_select.py:97-156`.
* **Analysis:**
  * PR #81 (`824d732`) added to `doc/tools/qvm-appmenus.rst:56`: `"An Icon field is given as the path of the icon file."`
  * `get_available()` (`__init__.py:284-290`) only rewrites `Icon` values starting with `'%VMDIR%/apps.icons/'`.
  * Entries without a custom icon have `Icon=%XDGICON%` in two common places:
    1. `receive.py:236-241` writes `Icon=%XDGICON%` whenever `'Icon'` is absent or icon retrieval fails without a cached fallback (`receive.py:347-354`).
    2. `qubesappmenus/qubes-start.desktop.template:5` has `Icon=%XDGICON%` with `Name=%VMNAME%: Start qube`, so every initialized TemplateVM or StandaloneVM has a `qubes-start.desktop` entry that returns `%XDGICON%`.
* **Independent reproduction (PR #81 head `496945d1ce`):**
  * `qvm-appmenus --force-root --get-available --file-field Icon work` printed:
    * `missingicon.desktop|Missing Icon File|<store>/appvms/work/apps.tempicons/missingicon.png` (`is_file: False`)
    * `noicon.desktop|No Icon App|%XDGICON%` (`is_file: False`)
    * `qubes-start.desktop|Start qube|%XDGICON%` (`is_file: False`)
    * `withicon.desktop|With Icon App|<store>/appvms/work/apps.tempicons/withicon.png` (`is_file: True`)
* **Scope notes:** Existing caller `qubes-manager/qubesmanager/appmenu_select.py:135-153` checks `if path.exists(icon_path):` and falls back to `QtGui.QIcon.fromTheme(self.vm.icon)` when `icon_path` is not a file, so PR #81 does not regress `qubes-manager`. The defect is specifically the unqualified documentation/CLI contract added by PR #81 at `doc/tools/qvm-appmenus.rst:56`.

---

Written with AI assistance: `ai-gateway/gemini/gemini-4-neon` independently verified all five GPT-6.3 Astra findings against the repository sources, PR #81 diff, and fresh offline scratch tests without human verification.
