# Context for REV-1041-BEN councils

All files below are verbatim copies. Source trees for reading: /srv/lanes/REV-1041-BEN/tmp/src/qubes-core-admin (main fb2b66d8, PR head on branch pr-1041 = 452403495fdd), /srv/lanes/REV-1041-BEN/tmp/src/qubes-core-admin-addon-whonix (main cc2b3689), /srv/lanes/REV-1041-BEN/tmp/src/qubes-core-admin-addon-kicksecure (main a889f199).


## Review 6355605085 by ben-grande (COMMENTED, 2026-12-15T17:02:44Z), full body

    > The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down.
    > 
    > Security grounds: a compromised qube can then call qrexec services that dom0 refused before the change.
    
    Well, yes, it can call, and it would be able to call on the next boot also. 
    
    > I reproduced it on Qubes OS 4.4.1 (development). Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations. The test showed no Tor bypass, IP address leak or code execution.
    
    > The qube is meant to get that access at its next start, when it runs the new template. Qubes OS 4.3 refuses this change while the qube runs, so it isn't affected.
    
    What I don't like is that this change is not deferred for the next boot is mostly usability, some policy denied popups will appear. So I am in favor for a fix in that direction, but I don't like the state of the current PR.
    
    Making a Whonix qube a non-Whonix qube might have other unintended circumstances, I don't know if there is a use-case for that. There is a use case for making a Kicksecure into Whonix-Workstation. 
    
    > The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template`. Record the old template in `property-pre-set:template` instead, the way the netvm handler records a deferred netvm change, so every handler of the change sees the template in use.
    
    The Whonix extension could have a `pre-set` that prevents deferred templates in case they change to a template which doesn't have `whonix-ws` feature.
    
    If the qrexec policy supported evaluation of features and features based on active_template, that tag system could be avoided, but that would be a major change to the policy parsing.
    
    @ArrayBolt3 @adrelanos Do you plan to support making a Whonix a non-Whonix?
    
    > I installed `qubes-core-dom0` built from `main` with and without this commit. Without this commit, the call above succeeds right after the template change. With this commit, the call is still refused after the change, and the tags follow the new template at shutdown. Switching to a Whonix-Workstation template and back now leaves `gui-events-max-delay` unset. The Kicksecure case used a Debian template with the `kicksecure` feature set. The two updated unit tests fail on `main` and pass with this commit, and lint passes.
    
    

## Inline comment 4933002020 by ben-grande on qubes/vm/appvm.py line 218 (2026-12-15T16:36:40Z)

    We avoid writing things on `pre-set` because any other `pre-set` can try to block the property change. On the `vm.mix.net` case, there are certain checks made to prevent writing things unless necessary.
    
    Although there are checks on `defer_template_change`, I'd rather avoid writing on `pre-set`.

## Inline comment 4933012306 by ben-grande on qubes/vm/dispvm.py line 942 (2026-12-15T16:37:20Z)

    https://github.com/QubesOS/qubes-core-admin/pull/1041/changes#r4933002020

## PR #1041 commit message (head 452403495fdd)

    Set active_template before template changes
    
    AppVM and DispVM set active_template to the old template only in their
    property-set:template handlers, when the template of a running qube
    changes for the first time. Extension handlers of that event run
    earlier, while active_template still has its default value, the new
    template. The Whonix and Kicksecure extensions then set the tags of the
    qube according to the new template at once, and tag-based qrexec policy
    changes for a qube that still runs the old system.
    
    Set active_template in a property-pre-set:template handler instead, as
    the netvm handler does for a deferred netvm change, so the old template
    is recorded before the new one is stored. Changing back to the template
    in use still resets active_template.
    
    Fixes QubesOS/qubes-issues#11418

## PR #1041 diff

```diff
diff --git a/qubes/tests/vm/appvm.py b/qubes/tests/vm/appvm.py
index e10f40321..a649c72d9 100644
--- a/qubes/tests/vm/appvm.py
+++ b/qubes/tests/vm/appvm.py
@@ -88,8 +88,19 @@ def defer_tpl(self, qube, template_alt):
             # Change active template while qube is running.
             with self.assertRaises(qubes.exc.QubesVMNotHaltedError):
                 qube.template = template_alt
+            self.assertTrue(qube.property_is_default("active_template"))
             return
 
+    active_seen = []
+
+    def ext_handler(vm, _event, **_kwargs):
+        active_seen.append(vm.active_template)
+
+    # Extensions register their handlers on LocalVM.
+    ext_handlers = qubes.vm.LocalVM.__handlers__["property-set:template"]
+    ext_handlers.add(ext_handler)
+    self.addCleanup(ext_handlers.discard, ext_handler)
+
     with mock.patch.object(qube, "get_power_state") as mock_power:
         mock_power.return_value = "Running"
         # Change active template while qube is running.
@@ -112,6 +123,9 @@ def defer_tpl(self, qube, template_alt):
         self.assertEqual(qube.active_template, template_orig)
         self.assertFalse(qube.property_is_default("active_template"))
 
+        # Extension handlers always saw the template in use.
+        self.assertEqual(active_seen, [template_orig] * 3)
+
     with (
         mock.patch.object(qube, "get_power_state") as mock_power,
         mock.patch.object(qube.app, "save", create=True) as mock_save,
diff --git a/qubes/vm/appvm.py b/qubes/vm/appvm.py
index a79fcdb0d..0af776ee1 100644
--- a/qubes/vm/appvm.py
+++ b/qubes/vm/appvm.py
@@ -58,19 +58,28 @@ def template_changed_update_storage_tree(vm):
         template_changed_update_storage(qube)
 
 
+def defer_template_change(vm, oldvalue=None, newvalue=None):
+    """
+    If qube is running, keep the template in use as ``active_template`` before
+    the template property changes, so handlers of the change already see it.
+    """
+    if oldvalue == newvalue or vm.is_halted():
+        return
+    if vm.property_is_default("active_template"):
+        vm.active_template = oldvalue
+
+
 def template_changed(vm, oldvalue=None, newvalue=None):
     """
-    React to template property change. If qube is running, defer the template
-    change for a later opportunity. If the qube is halted, update the storage
+    React to template property change. If a running qube gets back the template
+    in use, drop the deferral. If the qube is halted, update the storage
     of the qube and its descendants, to follow the hierarchy of the new
     template.
     """
     if oldvalue == newvalue:
         return
     if not vm.is_halted():
-        if vm.property_is_default("active_template"):
-            vm.active_template = oldvalue
-        elif newvalue == vm.active_template:
+        if newvalue == vm.active_template:
             del vm.active_template
         return
     template_changed_update_storage_tree(vm)
@@ -201,6 +210,13 @@ def on_property_pre_reset_template(self, event, name, oldvalue=None):
             )
         raise qubes.exc.QubesValueError("Cannot unset template")
 
+    @qubes.events.handler("property-pre-set:template")
+    def on_property_pre_set_template(
+        self, event, name, newvalue, oldvalue=None
+    ):
+        """Defer template change of running qube"""  # pylint: disable=unused-argument
+        defer_template_change(self, oldvalue=oldvalue, newvalue=newvalue)
+
     @qubes.events.handler("property-set:template")
     def on_property_set_template(self, event, name, newvalue, oldvalue=None):
         """Adjust root (and possibly other snap_on_start=True) volume
diff --git a/qubes/vm/dispvm.py b/qubes/vm/dispvm.py
index c8a3f9d93..0f7fd573b 100644
--- a/qubes/vm/dispvm.py
+++ b/qubes/vm/dispvm.py
@@ -923,7 +923,7 @@ def on_property_pre_set_template(
     ):
         """
         Forbid changing template of running disposable with ``auto_cleanup``
-        enabled.
+        enabled. Defer the change for other running disposables.
 
         :param str event: Event which was fired.
         :param str name: Property name.
@@ -937,6 +937,9 @@ def on_property_pre_set_template(
             raise qubes.exc.QubesVMNotHaltedError(
                 self, "Cannot change template while qube is running"
             )
+        qubes.vm.appvm.defer_template_change(
+            self, oldvalue=oldvalue, newvalue=newvalue
+        )
 
     @qubes.events.handler("property-set:template")
     def on_property_set_template(

```

## PR #1041 visible body, first three paragraphs (the part ben quoted)

    The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down.
    
    Security grounds: a compromised qube can then call qrexec services that dom0 refused before the change. I reproduced it on Qubes OS 4.4.1 (development). Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations. The test showed no Tor bypass, IP address leak or code execution. The qube is meant to get that access at its next start, when it runs the new template. Qubes OS 4.3 refuses this change while the qube runs, so it isn't affected.
    
    The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template`. Record the old template in `property-pre-set:template` instead, the way the netvm handler records a deferred netvm change, so every handler of the change sees the template in use.
    
    I installed `qubes-core-dom0` built from `main` with and without this commit. Without this commit, the call above succeeds right after the template change. With this commit, the call is still refused after the change, and the tags follow the new template at shutdown. Switching to a Whonix-Workstation template and back now leaves `gui-events-max-delay` unset. The Kicksecure case used a Debian template with the `kicksecure` feature set. The two updated unit tests fail on `main` and pass with this commit, and lint passes. Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md
    
    

## qubes-core-admin#870 review quotes (deferred templates)
- marmarek, https://github.com/QubesOS/qubes-core-admin/pull/870#discussion_r4243553793: "maybe for now it's enough to ensure `active_template` is set before `template`? In that case, unfortunate crash would at most mean non-default `active_template` with value still equal to `template`."
- ben-grande, https://github.com/QubesOS/qubes-core-admin/pull/870#discussion_r4247641187 (explains the crash case; on where to write it, per the EXP-U36-01-FABLE lane note): "I don't find a good place to write this. Placting it at `qubes.property` right after `instance._proprety_init(self, value)` seems wrong. Writing a temporary internal attribute on `property-pre-set:template` might do the job, but then to use it, `property-set:template` would have to work."
- marmarek, https://github.com/QubesOS/qubes-core-admin/pull/870#discussion_r4247854531: "There is no `await` between setting the template attribute itself (`instance._proprety_init(self, value)`) and setting active_template value, so it should be still okay if nobody calls app.save() in between (you either have both saved, or none)."

## Whonix add-on handler (qubeswhonix/__init__.py, main cc2b3689), the part that sets tags

```python
    def apply_tags_and_features(self, vm):
        """Apply the appropriate tags and features to Whonix-Gateway and
        Whonix-Workstation VMs."""
        if not isinstance(vm, qubes.vm.LocalVM):
            return

        if vm.features.check_with_template("kicksecure", None):
            return

        if vm.features.check_with_template("whonix-gw", None):
            vm.tags.add("anon-gateway")
            vm.tags.add("sdwdate-gui-server")
        else:
            vm.tags.discard("anon-gateway")
            vm.tags.discard("sdwdate-gui-server")

        if vm.features.check_with_template("whonix-ws", None):
            vm.tags.add("anon-vm")
            vm.tags.add("sdwdate-gui-client")
            if "gui-events-max-delay" not in vm.features:
                vm.features["gui-events-max-delay"] = 100
        else:
            vm.tags.discard("anon-vm")
            vm.tags.discard("sdwdate-gui-client")
        "property-set:template",
        "property-reset:active_template",
    )
    def on_property_set_template(
        self, vm, event, name, newvalue=None, oldvalue=None
    ):
        # pylint: disable=too-many-function-args
        # pylint: disable=too-many-positional-arguments,unused-argument
        """Add tags to AppVMs that become based upon Whonix."""
        self.apply_tags_and_features(vm)
```

## Kicksecure add-on (qubeskicksecure/__init__.py, main a889f199)

```python
    def apply_tags(self, vm):
        """Apply the appropriate tags to Kicksecure VMs."""
        if not isinstance(vm, qubes.vm.LocalVM):
            return

        if vm.features.check_with_template(
            "whonix-gw", None
        ) or vm.features.check_with_template("whonix-ws", None):
            return

        if vm.features.check_with_template("kicksecure", None):
            vm.tags.add("sdwdate-gui-client")
        else:
            vm.tags.discard("sdwdate-gui-client")

    @qubes.ext.handler("domain-add", system=True)
    def on_domain_add(self, app, _event, vm, **_kwargs):
        """Handle new AppVM created on kicksecure template and adjust its
        default settings
        """
        # pylint: disable=unused-argument
        self.apply_tags(vm)

    @qubes.ext.handler("features-request")
    def on_features_request(self, vm, _event, untrusted_features):
        """Handle kicksecure template advertising itself"""
        # Allow VM to advertise itself as kicksecure. But do not allow to drop
        #  that info on its own
        if not isinstance(vm, qubes.vm.templatevm.TemplateVM):
            return
        if "kicksecure" in untrusted_features:
            vm.features["kicksecure"] = True

    @qubes.ext.handler("domain-load")
    def on_domain_load(self, vm, _event):
        """Retroactively add tags to kicksecure."""
        self.apply_tags(vm)

    @qubes.ext.handler(
        "property-set:template",
        "property-reset:active_template",
    )
    def on_property_set_template(
        self, vm, event, name, newvalue=None, oldvalue=None
    ):
        """Add tags to AppVMs that become based upon Kicksecure."""
        # pylint: disable=too-many-positional-arguments,unused-argument
        self.apply_tags(vm)
```

## Scratch prototype of the proposed add-on change (unit check only, not for submission)

```diff
--- /srv/lanes/REV-1041-BEN/tmp/src/qubes-core-admin-addon-whonix/qubeswhonix/__init__.py	2026-12-15 21:29:54.554472341 +0000
+++ whonix/qubeswhonix/__init__.py	2026-12-15 21:42:26.666129322 +0000
@@ -284,4 +284,6 @@
         # pylint: disable=too-many-function-args
         # pylint: disable=too-many-positional-arguments,unused-argument
         """Add tags to AppVMs that become based upon Whonix."""
+        if event == "property-set:template" and not vm.is_halted():
+            return
         self.apply_tags_and_features(vm)

--- /srv/lanes/REV-1041-BEN/tmp/src/qubes-core-admin-addon-kicksecure/qubeskicksecure/__init__.py	2026-12-15 21:29:55.223458694 +0000
+++ kick/qubeskicksecure/__init__.py	2026-12-15 21:42:26.667129302 +0000
@@ -74,4 +74,6 @@
     ):
         """Add tags to AppVMs that become based upon Kicksecure."""
         # pylint: disable=too-many-positional-arguments,unused-argument
+        if event == "property-set:template" and not vm.is_halted():
+            return
         self.apply_tags(vm)

```

Result with the real add-on handlers on core-admin's TC_90_AppVM fixtures (tags shown: anon-vm, sdwdate-gui-client; 'after-shutdown' is after apply_deferred_template() with the qube halted):

```text
==== arm stock
CASE fedora->ws running: before=[] after-change=['anon-vm', 'sdwdate-gui-client'] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-template-alt
CASE ws->fedora running: before=['anon-vm', 'sdwdate-gui-client'] after-change=[] after-shutdown=[] active=test-inst-template
CASE kick->ws running: before=['sdwdate-gui-client'] after-change=['anon-vm', 'sdwdate-gui-client'] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-template-alt
CASE fedora->kick running: before=[] after-change=['sdwdate-gui-client'] after-shutdown=['sdwdate-gui-client'] active=test-inst-kick
CASE fedora->ws halted: before=[] after-change=['anon-vm', 'sdwdate-gui-client'] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-template-alt
CASE ws->fedora->ws running: before=['anon-vm', 'sdwdate-gui-client'] after-change=['anon-vm', 'sdwdate-gui-client'] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-template-alt
CASE ws->kick halted: before=['anon-vm', 'sdwdate-gui-client'] after-change=['anon-vm', 'sdwdate-gui-client'] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-kick
8 passed, 5 deselected, 1 warning in 0.47s
==== arm proto
CASE fedora->ws running: before=[] after-change=[] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-template-alt
CASE ws->fedora running: before=['anon-vm', 'sdwdate-gui-client'] after-change=['anon-vm', 'sdwdate-gui-client'] after-shutdown=[] active=test-inst-template
CASE kick->ws running: before=['sdwdate-gui-client'] after-change=['sdwdate-gui-client'] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-template-alt
CASE fedora->kick running: before=[] after-change=[] after-shutdown=['sdwdate-gui-client'] active=test-inst-kick
CASE fedora->ws halted: before=[] after-change=['anon-vm', 'sdwdate-gui-client'] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-template-alt
CASE ws->fedora->ws running: before=['anon-vm', 'sdwdate-gui-client'] after-change=['anon-vm', 'sdwdate-gui-client'] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-template-alt
CASE ws->kick halted: before=['anon-vm', 'sdwdate-gui-client'] after-change=['anon-vm', 'sdwdate-gui-client'] after-shutdown=['anon-vm', 'sdwdate-gui-client'] active=test-inst-kick
8 passed, 5 deselected, 1 warning in 0.56s
```
