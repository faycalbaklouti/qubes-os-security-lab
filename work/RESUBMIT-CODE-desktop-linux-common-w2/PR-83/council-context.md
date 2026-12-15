# Context for the #83 plan (QubesOS/qubes-desktop-linux-common, main 992d022c)

## Repository guide (qubes-code-quality references/repos/qubes-desktop-linux-common.md)
# qubes-desktop-linux-common

| | |
|---|---|
| Family | `desktop-ui` ([family guide](../families/desktop-ui.md)) |
| Languages | Python |
| Test | `PYTHONPATH=~/core-admin-client:~/linux-utils/imgconverter python3 -m coverage run -m unittest -v qubesappmenus.tests` |
| Lint | `PYTHONPATH=~/core-admin-client:~/linux-utils/imgconverter python3 -m pylint qubesappmenus` |
| Reuse | the allow-lists `fields_regexp` and `CATEGORIES_WHITELIST` in `qubesappmenus/receive.py`; `qubes.utils.sanitize_stderr_for_log`; extend existing helpers such as `_is_old_path` instead of adding parallel ones |
| Fixtures | `qubesappmenus/tests.py` stand-ins `TestVM`, `TestApp`, `TestFeatures` (`TC_00_Appmenus`) |

Read at `992d022cd39b` (main, 2026-08-08). PR data: 83 PRs (2017-07 to 2026-12). Commit data: non-merge commits since 2024-12-14, plus a 5-year view because the window is small.

## 1. What it is

The menu plumbing shared by every desktop: `qvm-appmenus` and `qvm-sync-appmenus` (`qubesappmenus/`), which turn the application list a qube reports into `.desktop` entries in dom0 or the GUI domain, the qubesd extension that keeps those menus updated on qube events (`qubesappmenusext/`), the `qubes-menus` XDG menu layout, `qvm-xkill`, and the Wayland session switch. `qubesappmenus/receive.py` parses data sent by qubes, so it is a trust boundary; `qubesappmenusext` runs inside qubesd.

## 2. Code style

- Python 3, not black-formatted (`black -l80 --check qubesappmenus` would change all 4 files); single quotes dominate (477 vs 102). `.pylintrc` sets `max-line-length=80`, but CI lints only `qubesappmenus`, and `qubesappmenusext/__init__.py` has lines up to 121 characters. Keep new lines within 80 and follow the file's quoting.
- pylint disables `fixme`, `duplicate-code`, `consider-using-f-string`, `inconsistent-return-statements`, `useless-object-inheritance` and a few more; fix the rest (for example add `@staticmethod` when pylint says `no-self-use`, [#26](https://github.com/QubesOS/qubes-desktop-linux-common/pull/26)).
- Typing is almost absent (2 of 39 functions in `qubesappmenus`, none in the extension) and not checked.
- Logging: `logging.getLogger(...)` with lazy `%s` args (`self.log = logging.getLogger('appmenus')`, `qubesappmenusext/__init__.py:34`). Output from a qube's service goes through `qubes.utils.sanitize_stderr_for_log` before it is logged (`qubesappmenusext/__init__.py:76-110`).
- Errors: raise `qubesadmin.exc.QubesException` (or its subclasses such as `QubesVMNotRunningError`) with a short message (`qubesappmenus/receive.py:155-158`); CLI tools catch them and print a friendly error ([#68](https://github.com/QubesOS/qubes-desktop-linux-common/pull/68)).
- Input from qubes (`qubesappmenus/receive.py`): read with fixed limits (`appmenus_line_size = 1024`, `appmenus_line_count = 100000`, lines 57-59), keep raw values in `untrusted_*` names, accept only keys in `fields_regexp` and values matching their allow-list regex (lines 61-71, 184-197), filter categories against `CATEGORIES_WHITELIST` (lines 73-121), and assert on separators and control characters (lines 173-179). Icons come through `qubesimgconverter`. A new field gets its own allow-list regex here; never pass a raw value on.
- Reuse and extend: grow existing helpers instead of adding parallel ones ("better extend `_is_old_path`, instead of adding separate function", [#59](https://github.com/QubesOS/qubes-desktop-linux-common/pull/59)); name options like other Qubes tools (`--force-root`, [#28](https://github.com/QubesOS/qubes-desktop-linux-common/pull/28)); parse simply (`line.split('=', 1)`, [#12](https://github.com/QubesOS/qubes-desktop-linux-common/pull/12)).
- New extension handlers follow the existing ones (`property-set:label`, `provides_network`) in `qubesappmenusext/__init__.py`.

## 3. Tests and CI

Unit tests are unittest in `qubesappmenus/tests.py` with hand-written stand-ins (`TestVM`, `TestApp`, `TestFeatures`, lines 62-141) and numbered names (`TC_00_Appmenus.test_000_...`, `test_100_get_appmenus`). Integration tests in `qubesappmenus/tests_integ.py` run on a Qubes test machine through `qubes.tests`. A test must call the new code ("The test you added does not call newly added `get_default_whitelist()` function", [#49](https://github.com/QubesOS/qubes-desktop-linux-common/pull/49)); behaviour changes such as file renames need a migration test ([#35](https://github.com/QubesOS/qubes-desktop-linux-common/pull/35)).

CI (`.gitlab-ci.yml`, `checks:tests`):

    sudo dnf install -y python3-pip xdg-utils GraphicsMagick
    pip3 install --quiet -r ci/requirements.txt
    git clone https://github.com/QubesOS/qubes-linux-utils ~/linux-utils
    git clone https://github.com/QubesOS/qubes-core-admin-client ~/core-admin-client
    (cd ~/core-admin-client; if [ -f setup.py ]; then python3 setup.py egg_info; else python3 -m pip install --quiet --no-deps -e .; fi)
    export PYTHONPATH=~/core-admin-client:~/linux-utils/imgconverter
    python3 -m pylint qubesappmenus
    python3 -m coverage run -m unittest -v qubesappmenus.tests

Coverage goes to Codecov (`ci/codecov-wrapper -F unittests`). Package builds come from the `devel` templates. Maintainers schedule openQA for changes to the extension ([#74](https://github.com/QubesOS/qubes-desktop-linux-common/pull/74)); failures show up in the qubesd journal ([#71](https://github.com/QubesOS/qubes-desktop-linux-common/pull/71)).

## 4. Packaging

- `rpm_spec/desktop-linux-common.spec.in` lists each module, template and test file of `qubesappmenus` and `qubesappmenusext`, plus `qubes-menus` and `wayland` subpackages. A new file needs a `%files` line. Debian splits the same files across `debian/qubes-desktop-linux-common.install` and `debian/qubes-menus.install`.
- Man pages are `doc/tools/qvm-appmenus.rst` and `qvm-xkill.rst`; a changed CLI option changes its page. Use argparse features the target Python has (the `deprecated` option needs Python 3.13, so it can't go to R4.2, [#72](https://github.com/QubesOS/qubes-desktop-linux-common/pull/72)).
- Shared files get shared names ("A menu file in a common package should have a common name", [#25](https://github.com/QubesOS/qubes-desktop-linux-common/pull/25)); package relations are chosen with future splits in mind ([#24](https://github.com/QubesOS/qubes-desktop-linux-common/pull/24)).
- `version` (4.4.0) changes only in marmarek's `version X` commits (6 in the window, 54 of 55 ever). PRs don't bump.

## 5. Commits

21 human non-version commits since 2024-12-14, 8 of them by an account that disclosed AI use elsewhere; without those, 13 commits. The 5-year view without them has 51 commits.

| Measure | Window, strict (13) | 5 years, strict (51) |
|---|---|---|
| Subject median / p90 | 34 / 54 chars | 44 / 63 chars |
| `component: summary` | 38% | 31% (`appmenus:` 5, `ci:` 4, `qvm-appmenus:` 2, `tests:` 2) |
| Body present / median lines | 54% / 2 | 73% / 2 |
| Issue references | 4 commits (window, all) | 13; forms `Fixes QubesOS/qubes-issues#N`, `For QubesOS/qubes-issues#N`, bare `QubesOS/qubes-issues#N` |

Prefixed subjects are lowercase after the prefix (10 of 12); plain subjects are capitalized imperatives ("Fix wrong event name", "Disable wayland session by default"). Authors over 5 years: marmarek 24, marmarta 12. Merges: marmarek, signed `Merge remote-tracking branch 'origin/pr/N'` (71 of 71 merged PRs); 4 of 4 merges in the window copy the PR description.

## 6. PR descriptions

71 merged human PRs: median 11 visible words, p75 22, p90 34 (68 without AI-disclosing accounts: 11 / 20 / 32). 27% reference an issue, 11% mention testing, 4% use bullets, 11% are empty, no images, headings or `<details>`.

- [#70](https://github.com/QubesOS/qubes-desktop-linux-common/pull/70) (marmarek, 29 words): what and why, the opt-in package, the issue line.
- [#64](https://github.com/QubesOS/qubes-desktop-linux-common/pull/64) (marmarek, 11 words): "In practice, do not modify system state when running unit tests."
- [#68](https://github.com/QubesOS/qubes-desktop-linux-common/pull/68) (contributor, 30 words): the user-visible error message and the issue.

Closed without merge: 3 human PRs, all superseded by a later design (new menu, [#18](https://github.com/QubesOS/qubes-desktop-linux-common/pull/18)) or dropped platforms ([#4](https://github.com/QubesOS/qubes-desktop-linux-common/pull/4)).

## 7. What reviewers ask for

marmarek does nearly all reviews; ben-grande reviews CI and recent contributor PRs.
- **Tests that exercise the change**: [#49](https://github.com/QubesOS/qubes-desktop-linux-common/pull/49), [#35](https://github.com/QubesOS/qubes-desktop-linux-common/pull/35), [#19](https://github.com/QubesOS/qubes-desktop-linux-common/pull/19).
- **Reuse and naming consistency**: [#59](https://github.com/QubesOS/qubes-desktop-linux-common/pull/59), [#28](https://github.com/QubesOS/qubes-desktop-linux-common/pull/28), "Update this similar to final version in core-admin-client" ([#16](https://github.com/QubesOS/qubes-desktop-linux-common/pull/16)).
- **Packaging that doesn't break other users**: blocking `gnome-menus` "will break app applications that use the library" ([#25](https://github.com/QubesOS/qubes-desktop-linux-common/pull/25)); [#24](https://github.com/QubesOS/qubes-desktop-linux-common/pull/24).
- **Tested on Qubes**: "Jayant, are you using QubesOS? Do you need instructions how to test it locally?" ([#74](https://github.com/QubesOS/qubes-desktop-linux-common/pull/74)); fixes that still fail in the journal go back ([#71](https://github.com/QubesOS/qubes-desktop-linux-common/pull/71)).
- **Clean branch, green CI before asking for review**: "Wait for CI to finish to request a review." ([#73](https://github.com/QubesOS/qubes-desktop-linux-common/pull/73)).

## 8. Avoid

- Loosening an allow-list in `receive.py` or forwarding a value that skipped it.
- Blocking errors in `qubesappmenusext` paths: they run inside qubesd on every qube event.
- New helper functions next to an existing one that could take a parameter.
- Reformatting the module (it isn't black-formatted) or touching `qubesappmenusext` style beyond the change.
- Long descriptions: past about 35 words you are beyond what 90% of merged PRs here use.

## 9. Sources

Commit `992d022cd39b`; `.gitlab-ci.yml`, `.pylintrc`, `.coveragerc`, `setup.py`, `rpm_spec/desktop-linux-common.spec.in`, `debian/*.install`, `qubesappmenus/receive.py`, `qubesappmenusext/__init__.py`, `qubesappmenus/tests.py`. Data: the GitHub PR export the PR export (2026-12-14) (83 PRs), `data/commit_norms_human.json`, `data/commit_norms_5y_quiet_repos.json`, `data/sensitivity_strict_human.json`, `data/pr_stats.json`, `data/review_stats.json`.

## qubesappmenusext/__init__.py on main (update_appmenus, handlers)
```python

    async def update_appmenus(self, vm):
        guivm = vm.guivm
        if not guivm:
            self.log.warning("VM for '%s' does not have GUI VM, not updating menu", vm.name)
            return
        if not guivm.is_running():
            self.log.warning("GUI VM for '%s' is not running, queueing menu update", vm.name)
            # please no async code between those two calls
            current_queue = guivm.features.get('menu-update-pending-for', '').split()
            if vm.name not in current_queue:
                guivm.features['menu-update-pending-for'] = ' '.join(current_queue + [vm.name])
            return
        self.log.info("Updating appmenus for '%s' in '%s'", vm.name, guivm.name)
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

    async def remove_appmenus(self, vm_name, guivm):
        if not guivm:
            self.log.warning("VM for '%s' does not have GUI VM, not removing menu", vm_name)
            return
        if not guivm.is_running():
            self.log.warning("GUI VM for '%s' is not running, queueing menu removal", vm_name)
            # please no async code between those two calls
            current_queue = guivm.features.get('menu-remove-pending-for', '').split()
            if vm_name not in current_queue:
                guivm.features['menu-remove-pending-for'] = ' '.join(current_queue + [vm_name])
            return
        self.log.info("Removing appmenus for '%s' in '%s'", vm_name, guivm.name)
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

    @qubes.ext.handler('domain-create-on-disk')
    async def create_on_disk(self, vm, event):
        await self.update_appmenus(vm)

    @qubes.ext.handler('domain-clone-files')
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))

    @qubes.ext.handler('property-set:provides_network')
    def provides_network_setter(self, vm, event, **kwargs):
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))

    @qubes.ext.handler('property-set:template_for_dispvms')
    def template_for_dispvms_setter(self, vm, event, **kwargs):
        if vm.app.vmm.offline_mode:
            return
        if not vm.features.get('appmenus-dispvm', False):
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))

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

    @qubes.ext.handler('domain-feature-delete:appmenus-dispvm')
    def on_feature_del_appmenus_dispvm(self, vm, event, feature):
        if vm.app.vmm.offline_mode:
            return
        if not getattr(vm, 'template_for_dispvms', False):
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))

    @qubes.ext.handler('domain-feature-set:appmenus-dispvm')
    def on_feature_set_appmenus_dispvm(self, vm, event, feature,
            value, oldvalue=None):
        if vm.app.vmm.offline_mode:
            return
        if not getattr(vm, 'template_for_dispvms', False):
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))

    @qubes.ext.handler('domain-feature-set:menu-items')
    def on_feature_set_menu_items(self, vm, event, feature,
            value, oldvalue=None):
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))

    @qubes.ext.handler('domain-feature-delete:internal')
    def on_feature_del_internal(self, vm, event, feature):
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        self.vm_tasks[vm.name].append(
            asyncio.ensure_future(self.update_appmenus(vm)))

    @qubes.ext.handler('domain-feature-set:internal')
    def on_feature_set_internal(self, vm, event, feature, value,
            oldvalue=None):
        if vm.app.vmm.offline_mode:
            return
        self.collect_done_tasks(vm)
        if value:
            self.vm_tasks[vm.name].append(
                asyncio.ensure_future(self.remove_appmenus(vm.name, vm.guivm)))

    @qubes.ext.handler('domain-start')
    async def on_domain_start(self, vm, event, **kwargs):
        """Process queued menu updates"""
```

## Extension part of the current PR head 9428ee94
```diff
diff --git a/qubesappmenusext/__init__.py b/qubesappmenusext/__init__.py
index 50a521f..a521c40 100644
--- a/qubesappmenusext/__init__.py
+++ b/qubesappmenusext/__init__.py
@@ -28,6 +28,12 @@ import qubes.ext
 from qubes.utils import sanitize_stderr_for_log
 
 
+def is_auto_cleanup_dispvm(vm):
+    """Disposable removed on shutdown. qvm-appmenus does not create menu
+    entries or icons for it, see qubesappmenus.Appmenus.appmenus_create()"""
+    return vm.klass == 'DispVM' and vm.auto_cleanup
+
+
 class AppmenusExtension(qubes.ext.Extension):
     def __init__(self, *args):
         super(AppmenusExtension, self).__init__(*args)
@@ -111,6 +117,8 @@ class AppmenusExtension(qubes.ext.Extension):
 
     @qubes.ext.handler('domain-create-on-disk')
     async def create_on_disk(self, vm, event):
+        if is_auto_cleanup_dispvm(vm):
+            return
         await self.update_appmenus(vm)
 
     @qubes.ext.handler('domain-clone-files')
@@ -159,6 +167,8 @@ class AppmenusExtension(qubes.ext.Extension):
     def label_setter(self, vm, event, **kwargs):
         if vm.app.vmm.offline_mode:
             return
+        if is_auto_cleanup_dispvm(vm):
+            return
         self.collect_done_tasks(vm)
         self.vm_tasks[vm.name].append(
             asyncio.ensure_future(self.update_appmenus(vm)))
@@ -189,8 +199,9 @@ class AppmenusExtension(qubes.ext.Extension):
         if oldvalue and oldvalue != newvalue:
             self.vm_tasks[vm.name].append(
                 asyncio.ensure_future(self.remove_appmenus(vm.name, oldvalue)))
-        self.vm_tasks[vm.name].append(
-            asyncio.ensure_future(self.update_appmenus(vm)))
+        if not is_auto_cleanup_dispvm(vm):
+            self.vm_tasks[vm.name].append(
+                asyncio.ensure_future(self.update_appmenus(vm)))
 
     @qubes.ext.handler('domain-feature-delete:appmenus-dispvm')
     def on_feature_del_appmenus_dispvm(self, vm, event, feature):
@@ -218,6 +229,8 @@ class AppmenusExtension(qubes.ext.Extension):
             value, oldvalue=None):
         if vm.app.vmm.offline_mode:
             return
+        if is_auto_cleanup_dispvm(vm):
+            return
         self.collect_done_tasks(vm)
         self.vm_tasks[vm.name].append(
             asyncio.ensure_future(self.update_appmenus(vm)))
@@ -226,6 +239,8 @@ class AppmenusExtension(qubes.ext.Extension):
     def on_feature_del_internal(self, vm, event, feature):
         if vm.app.vmm.offline_mode:
             return
+        if is_auto_cleanup_dispvm(vm):
+            return
         self.collect_done_tasks(vm)
         self.vm_tasks[vm.name].append(
             asyncio.ensure_future(self.update_appmenus(vm)))
```

## Test stand-ins on main (qubesappmenus/tests.py)
```python
class TestVM(object):
    # pylint: disable=too-few-public-methods
    app = TestApp()

    def __init__(self, name, klass, **kwargs):
        self.running = False
        self.is_template = False
        self.template_for_dispvms=False
        self.name = name
        self.klass = klass
        self.log = logging.getLogger('qubesappmenus.tests')
        self.features = TestFeatures(self)
        for k, v in kwargs.items():
            setattr(self, k, v)

    def is_running(self):
        return self.running

    def __str__(self):
        return self.name

    @property
    def icon(self):
        raw_icon_name = 'red'
        if self.klass == 'TemplateVM':
            return 'templatevm-' + raw_icon_name
        if self.klass == 'DispVM':
            return 'dispvm-' + raw_icon_name
        if self.features.get('servicevm', False):
            return 'servicevm-' + raw_icon_name
        return 'appvm-' + raw_icon_name

class TestAppmenusExtVM(object):
    # pylint: disable=too-few-public-methods
    app = TestAppmenusExtApp()

    def __init__(self, template_for_dispvms=False,
            appmenus_dispvm=False):
        self.name = 'test-ext-vm'
        self.template_for_dispvms = template_for_dispvms
        self.features = TestFeatures(self)
        if appmenus_dispvm:
            self.features['appmenus-dispvm'] = '1'

VMPREFIX = 'test-'

class TC_00_Appmenus(unittest.TestCase):
    """Unittests for appmenus, theoretically runnable from git checkout"""
    def setUp(self):
        self.maxDiff = None
        super(TC_00_Appmenus, self).setUp()
        vmname = VMPREFIX + 'standalone'
        self.standalone = TestVM(
            name=vmname,
            klass='StandaloneVM',
            updateable=True,
        )
        vmname = VMPREFIX + 'template'
        self.template = TestVM(
            name=vmname,
            klass='TemplateVM',
            updateable=True,
        )
        vmname = VMPREFIX + 'vm'
        self.appvm = TestVM(
            name=vmname,
            klass='AppVM',
            template=self.template,
            updateable=False,
        )
        self.app = TestApp()
        self.ext = qubesappmenus.Appmenus()
        self.basedir_obj = tempfile.TemporaryDirectory()
        self.basedir = self.basedir_obj.name
        self.basedir_patch = unittest.mock.patch('qubesappmenus.basedir',
            self.basedir)
        self.basedir_patch.start()

    def _make_desktop_name(self, vm, appmenu_basename):
        return os.path.join(self.ext.appmenus_dir(vm),
                            self.ext.desktop_name(vm, appmenu_basename))
```
Note: setup.py registers qubesappmenus.tests under the qubes.tests.extra entry point, so core-admin's test runner loads this module too.
