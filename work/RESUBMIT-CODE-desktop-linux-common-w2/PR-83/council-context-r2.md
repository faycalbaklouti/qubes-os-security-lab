# Context for the #83 plan, round 2 (QubesOS/qubes-desktop-linux-common, main 992d022c)

The repository guide is attached separately by the council. Round 1: GPT 6.3 Astra's points are answered in
round-1/RESPONSES.md (copied below the code); the two Gemini critics timed out.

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

## qubesappmenus/__init__.py on main: appmenus_init() and appmenus_update(), run by the skipped qvm-appmenus --update
```python
    def appmenus_init(self, vm, src=None):
        """Initialize directory structure on VM creation, copying appropriate
        data from VM template if necessary

        :param vm:
        :param src: source VM to copy data from
        """
        prefix_dir = os.path.join(basedir, vm.name)
        os.makedirs(prefix_dir, exist_ok=True)
        clone_from_src = src is not None
        if src is None:
            try:
                src = vm.template
            except AttributeError:
                pass
        own_templates_dir = os.path.join(prefix_dir,
                                         AppmenusSubdirs.templates_subdir)
        own_template_icons_dir = os.path.join(
            prefix_dir, AppmenusSubdirs.template_icons_subdir)
        if src is None:
            os.makedirs(own_templates_dir, exist_ok=True)
            os.makedirs(os.path.join(prefix_dir,
                                     AppmenusSubdirs.template_icons_subdir),
                        exist_ok=True)

            vm.log.info("Creating appmenus directory: {0}".format(
                own_templates_dir))
            with open(
                    os.path.join(own_templates_dir, 'qubes-start.desktop'),
                    'wb') as qubes_start_f:
                data = importlib.resources.files(__package__).joinpath(
                    'qubes-start.desktop.template').read_bytes()
                qubes_start_f.write(data)

        source_whitelist_filename = 'vm-' + AppmenusSubdirs.whitelist
        if src and ('default-menu-items' in src.features or os.path.exists(
                os.path.join(prefix_dir, source_whitelist_filename))):
            vm.log.info("Creating default whitelisted apps list: {0}".
                        format(prefix_dir + '/' + AppmenusSubdirs.whitelist))
            if 'menu-items' not in vm.features:
                if 'default-menu-items' in src.features:
                    vm.features['menu-items'] = \
                        src.features['default-menu-items']
                else:
                    self.set_whitelist(vm, retrieve_list(os.path.join(
                        prefix_dir, source_whitelist_filename)))

    def appmenus_update(self, vm, force=False):
        """Update (regenerate) desktop files and icons for this VM and (in
        case of template) child VMs"""
        if not os.path.exists(os.path.join(basedir, vm.name)):
            self.appmenus_init(vm)
        self.appicons_create(vm, force=force)
        self.appmenus_create(vm, force=force, refresh_cache=False)
        if hasattr(vm, 'appvms'):
            for child_vm in vm.appvms:
                if getattr(child_vm, 'guivm') != vm.app.local_name:
                    continue
                try:
                    self.appicons_create(child_vm, force=force)
                    self.appmenus_create(child_vm, refresh_cache=False)
                except Exception as e:  # pylint: disable=broad-except
                    child_vm.log.error("Failed to recreate appmenus for "
                                       "'{0}': {1}".format(child_vm.name,
                                                           str(e)))
        subprocess.call(['xdg-desktop-menu', 'forceupdate'])
        if 'KDE_SESSION_UID' in os.environ:
            subprocess.call([
                'kbuildsycoca' + os.environ.get('KDE_SESSION_VERSION', '4')])
```

## The revision (head a4080c64, tree 5b0d4294) as it stands
```diff
diff --git a/qubesappmenus/tests.py b/qubesappmenus/tests.py
index 1083f79..564a2ff 100644
--- a/qubesappmenus/tests.py
+++ b/qubesappmenus/tests.py
@@ -22,6 +22,7 @@
 # Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301,
 # USA.
 
+import asyncio
 import io
 import os
 import shutil
@@ -246,6 +247,23 @@ class TC_00_Appmenus(unittest.TestCase):
             True)
 
 
+    def test_000_appmenus_ext_auto_cleanup_dispvm_not_updated(self):
+        ext = qubesappmenusext.AppmenusExtension()
+        guivm = TestVM('dom0', 'AdminVM', running=True,
+            run_service_for_stdio=unittest.mock.AsyncMock())
+        dispvm = TestVM('disp1234', 'DispVM', guivm=guivm, auto_cleanup=True)
+        named = TestVM('test-named-dispvm', 'DispVM', guivm=guivm,
+            auto_cleanup=False)
+        loop = asyncio.new_event_loop()
+        self.addCleanup(loop.close)
+
+        loop.run_until_complete(ext.update_appmenus(dispvm))
+        guivm.run_service_for_stdio.assert_not_called()
+
+        loop.run_until_complete(ext.update_appmenus(named))
+        guivm.run_service_for_stdio.assert_called_once_with(
+            'qubes.UpdateAppMenusFor+test-named-dispvm')
+
     def test_000_templates_dirs(self):
         self.assertEqual(
             self.ext.templates_dirs(self.standalone),
diff --git a/qubesappmenusext/__init__.py b/qubesappmenusext/__init__.py
index 50a521f..da7e5e1 100644
--- a/qubesappmenusext/__init__.py
+++ b/qubesappmenusext/__init__.py
@@ -57,6 +57,9 @@ class AppmenusExtension(qubes.ext.Extension):
             self.log.warning('Command \'%s\' failed', ' '.join(command))
 
     async def update_appmenus(self, vm):
+        if vm.klass == 'DispVM' and vm.auto_cleanup:
+            # qvm-appmenus creates no menus for it
+            return
         guivm = vm.guivm
         if not guivm:
             self.log.warning("VM for '%s' does not have GUI VM, not updating menu", vm.name)
```

## How the app menu shows a running auto-cleanup disposable (installed package on a Qubes OS 4.3.2 dom0)
```
## qubes_menu/vm_manager.py (qubes-desktop-linux-menu 1.2.11)
    def __init__(self, vm: QubesVM):
        self.vm = vm
        self.vm_name = str(vm)
        self.vm_klass = vm.klass

        if self.vm.klass == "DispVM" and self.vm.auto_cleanup:
            self.parent_vm = self.vm.template
            self.sort_name = (
                f"{str(self.parent_vm.name).lower()} :{self.vm_name.lower()}"
            )
        else:
            self.parent_vm = None
            # the space here is to assure correct sorting for dispvm children
            self.sort_name = self.vm_name.lower() + " "

## qubes_menu/desktop_file_manager.py
    def get_command_for_vm(self, vm=None):
        """Get execution command for a specified VM. We're not using contents
        of an Exec field directly because freshly-minted DispVMs don't have
         their own .desktop files."""
        command = self.exec
        if vm and not self.vm:
            logger.warning(
                "Unexpected command: cannot run local"
                " application for a non-local VM: %s",
                vm,
            )
            return command
        if vm and str(self.vm) != str(vm):
            # replace name of the old VM - used for opening apps from DVM
            # template in their child dispvm
            if len(command) < 6 or command[5] != str(self.vm):
                logger.error("Unexpected command for a disposable VM: %s", command)
                return []
            return command[:5] + [str(vm)] + command[6:]
        return command
```

## Round 1 responses

# Responses to council RESUBMIT-CODE-dlc-w2-83, round 1 (plan)

Author: anthropic/claude-opus-5-5. Round result: incomplete (GPT 6.3 Astra valid; Gemini 4 Neon and Gemini 4 Carbon
timed out after 900 s with no review, so they count as not done). Round 2 runs on the revised plan.
`git diff --shortstat origin/main...HEAD` of the revision before this round: 2 files changed, 21 insertions(+)
(head a4080c64, tree 5b0d4294); after: unchanged (no code change from this round).

## openai/gpt-6.3-astra

BLOCKING 1, skipped `appmenus_init()` side effect (`menu-items` from `default-menu-items`). Accepted as a check and a
documented difference; no code change (C3.8 (a) does not apply, nothing to fix in the owner).
- The difference is real but narrow. core-admin copies the disposable template's features to a new disposable, so it
  already has `menu-items` whenever its template has them, and then `appmenus_init()` changes nothing. Only when the
  disposable template has `default-menu-items` but no `menu-items` did the skipped run set the disposable's
  `menu-items`. On `main` that set also fires `domain-feature-set:menu-items`, so one more no-op update follows.
- Nothing reads an auto-cleanup disposable's own `menu-items`. `appmenus_create()` and `appicons_create()` return
  early for it. The app menu (qubes-desktop-linux-menu 1.2.11) never reads the feature; it shows such a disposable as
  a child of its template (`vm_manager.py`: `if self.vm.klass == "DispVM" and self.vm.auto_cleanup: self.parent_vm =
  self.vm.template`). It starts apps in it from the template's entries, because "freshly-minted DispVMs don't have
  their own .desktop files" (`desktop_file_manager.py`, `get_command_for_vm()`). qubes-desktop-linux-manager 4.3.26
  (`qubes_config`, `qui`) has no reference to `menu-items`.
- The current PR head (9428ee94) skips the same runs, so this is no change against what is already proposed.
- Live check added to the plan (second bare-metal run): a disposable template with `default-menu-items` and no
  `menu-items`; on `main` and on the revision, the disposable's `menu-items` while it runs, the appmenus journal lines,
  and the dom0 menu files of the disposable and of its template. The result goes into FACTS.md either way.

BLOCKING 2, journal counts don't prove the regression cases. Accepted; added to the second run, per arm:
"Failed to update/remove appmenus" journal lines and qubesd tracebacks; the menu files of a named disposable while it
exists and their removal after `qvm-remove`; an app qube's label change (icons re-tinted, menu files rewritten); a
TemplateVM clone (menu files created by `domain-clone-files`, rewritten on a label change); `qvm-sync-appmenus` run for
a running auto-cleanup disposable, and its stored files gone after the disposable is removed; and a full-screen capture
of the Qubes app menu open on the disposable template, on `main` and on the revision.

NON-BLOCKING:
- Guard before `guivm = vm.guivm`, exact predicate, one comment, nothing else touched: already so in the revision.
- Second test case with a stopped GUI qube checking `menu-update-pending-for`: rejected. The early return comes before
  both the call and the queueing, so a second case runs the same line again (C4.3: one test per behaviour the commit
  message names; no test that only reaches a guard). The live run covers the queue path implicitly: none of the
  disposables reaches `qvm-appmenus` at all.
- Timing: accepted. Request counts are the primary result in FACTS.md. A time is given only from a separate startup
  measurement (time until the command's output, interleaved blocks of runs on `main` and the revision, one warm-up per
  block, every value and the median listed); if the ranges overlap, FACTS.md says so and the prose step may drop it.
- "same condition in six places": fixed in PLAN.md ("one helper, called by five handlers").
- "up to three times" wording, "GUI qube", "saves nothing", "negligible", "including future callers", "conflict goes
  away": fixed in PLAN.md. The merge with #81 was checked on the revised tree: `git merge-tree --write-tree` of
  a4080c64 and #81's head is clean (before: a conflict in `create_on_disk()`).
- "GUI qube" and "AppVMs": accepted. The Qubes glossary terms are "interface qube" (for GuiVM, GUI domain) and
  "app qube" (DOCS.md section 6, [GL]); PLAN.md now uses them, and FACTS.md passes them to the prose step. Code
  identifiers and quoted log lines ("GUI VM for '%s' ...") stay as they are.
- "The open PR (head 9428ee94) solves it" and "Chosen: B (recorded after the council round)": rejected for PLAN.md,
  which is the internal planning record the council skill asks for. The PR text is regenerated later from FACTS.md
  and the final diff (D1.1, D2.9).

CHOICE agreed: B.
