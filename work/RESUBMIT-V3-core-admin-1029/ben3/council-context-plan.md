# Context for the plan round: QubesOS/qubes-core-admin#1044 revision after ben-grande's review

## ben-grande, #1044 issue comment 7821201640 (2026-12-17T21:15:25Z), verbatim

```
> Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached

Ok, I don't like how it was and neither how it is now. It also doesn't fix the original issue: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989, because `detach_network` failure can break the loop also.
```

## r4947852989 (our answer on #1029, 16 Dec 14:53 UTC), verbatim

```
The second loop fires `property-pre-set:netvm` per qube. Since the handler ends with `detach_network()`, a later qube could refuse after earlier ones had already detached. The refusal leaves `default_netvm` unchanged, so `on_property_set_default_netvm()` never runs and those qubes stay disconnected. The first loop checks all qubes before detaching any. Without those three lines, the new app test fails because `detach_network()` is called twice. The `pre-set` check covers direct `netvm` changes and has no side effects when repeated.
```

## ben-grande earlier (r4959664519, 17 Dec 09:03 UTC)

```
It is worth it, because in the future, there might be a some rejection/exception raised on `property-pre-set:netvm`, and `pre_event` handlers should really avoid writing things. Even if it is a PR separate from this one.
```

## #1044 body (current, posted 20:41 UTC)

```
Reapplying the default net qube disconnects running qubes that inherit it. `property-pre-set:netvm` detaches them, but `property-reset:netvm` skips reattachment because the values match.

If a pre-set handler refuses a `default_netvm` change, earlier running qubes stay disconnected and paused ones keep a deferred change. Today, handlers can refuse only before the first detach. ben-grande raised the later case in #1029.

Pre-set now only checks the new value. `property-set:netvm` detaches the old vif just before attaching the new net qube, or defers the change for a paused qube. Deferred removals also fire `property-set:netvm`. `detach_network()` now gets the interface from the libvirt domain instead of `netvm`.

Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached. Retrying a switch to another net qube detaches again, but retrying a removal, a reset to the default or a `default_netvm` change doesn't. Should `property-set:netvm` report detach failures like attach failures, or fail closed and disconnect the qube?

#1042 conflicts in `property-pre-set:netvm` (`qubes/vm/mix/net.py`). Once either merges, I'll rebase the other.```

## #1044 diff against main fb2b66d8 (tree ef1bd7e4)

```diff
diff --git a/qubes/app.py b/qubes/app.py
index f1c806e9..f83b8b40 100644
--- a/qubes/app.py
+++ b/qubes/app.py
@@ -2045,8 +2045,7 @@ class Qubes(qubes.PropertyHolder):
         for vm in self.domains:
             if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
                 # Use pre-set event instead of pre-reset, so it can get both
-                # old and new values, and perform necessary actions.
-                # Especially, it needs to detach old netvm.
+                # old and new values, and perform necessary checks.
                 vm.fire_event(
                     "property-pre-set:netvm",
                     pre_event=True,
diff --git a/qubes/tests/app.py b/qubes/tests/app.py
index 1b66fe22..dc340949 100644
--- a/qubes/tests/app.py
+++ b/qubes/tests/app.py
@@ -1504,6 +1504,68 @@ class TC_90_Qubes(qubes.tests.QubesTestCase):
 
         self.app.default_netvm = None
 
+    def _add_netvm(self, name):
+        return self.app.add_new_vm(
+            "AppVM",
+            name=name,
+            template=self.template,
+            label="red",
+            provides_network=True,
+            netvm=None,
+        )
+
+    def test_210_default_netvm_set_same(self):
+        netvm = self._add_netvm("netvm1")
+        self.app.default_netvm = netvm
+        with (
+            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
+            mock.patch(
+                "qubes.vm.mix.net.NetVMMixin.attach_network"
+            ) as mock_attach,
+            mock.patch(
+                "qubes.vm.mix.net.NetVMMixin.detach_network", autospec=True
+            ) as mock_detach,
+        ):
+            self.app.default_netvm = netvm
+            detached = [call.args[0] for call in mock_detach.call_args_list]
+            self.assertNotIn(self.appvm, detached)
+            mock_attach.assert_not_called()
+
+        self.app.default_netvm = None
+
+    def test_211_default_netvm_change_refused(self):
+        netvm1 = self._add_netvm("netvm1")
+        netvm2 = self._add_netvm("netvm2")
+        refusing_vm = self.app.add_new_vm(
+            "AppVM", name="test-vm", template=self.template, label="red"
+        )
+        self.app.default_netvm = netvm1
+
+        def refuse(subject, event, **kwargs):
+            # pylint: disable=unused-argument
+            raise qubes.exc.QubesValueError("refused")
+
+        refusing_vm.add_handler("property-pre-set:netvm", refuse)
+        self.addCleanup(
+            refusing_vm.remove_handler, "property-pre-set:netvm", refuse
+        )
+        with (
+            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
+            mock.patch(
+                "qubes.vm.qubesvm.QubesVM.is_paused",
+                lambda vm: vm is self.appvm_alt,
+            ),
+            mock.patch(
+                "qubes.vm.mix.net.NetVMMixin.detach_network"
+            ) as mock_detach,
+        ):
+            with self.assertRaises(qubes.exc.QubesValueError):
+                self.app.default_netvm = netvm2
+            mock_detach.assert_not_called()
+
+        self.assertIs(self.appvm.netvm, netvm1)
+        self.assertNotIn("deferred-netvm-original", self.appvm_alt.features)
+
     def test_300_preload_default_dispvm(self):
         """Fire event for new setting from no previous one."""
         self.appvm.features["preload-dispvm-max"] = "1"
diff --git a/qubes/vm/mix/net.py b/qubes/vm/mix/net.py
index 8fabb070..e8e23e56 100644
--- a/qubes/vm/mix/net.py
+++ b/qubes/vm/mix/net.py
@@ -378,13 +378,12 @@ class NetVMMixin(qubes.events.Emitter):
             newvalue=self.netvm,
             oldvalue=oldvalue,
         )
-        if self.netvm:
-            self.fire_event(
-                "property-set:netvm",
-                name="netvm",
-                newvalue=self.netvm,
-                oldvalue=oldvalue,
-            )
+        self.fire_event(
+            "property-set:netvm",
+            name="netvm",
+            newvalue=self.netvm,
+            oldvalue=oldvalue,
+        )
         del self.features["deferred-netvm-original"]
         # Guarantee that uplink has been concluded (established or absent).
         await asyncio.wait_for(
@@ -458,10 +457,6 @@ class NetVMMixin(qubes.events.Emitter):
         if not self.is_running():
             raise qubes.exc.QubesVMNotRunningError(self)
         deferred_from = self.features.get("deferred-netvm-original", None)
-        if self.netvm is None and deferred_from is None:
-            raise qubes.exc.QubesVMError(
-                self, "netvm should not be {}".format(self.netvm)
-            )
 
         # Properties extracted from libvirt_domain to support deferred netvm.
         root = lxml.etree.fromstring(self.libvirt_domain.XMLDesc())
@@ -610,30 +605,25 @@ class NetVMMixin(qubes.events.Emitter):
                     ),
                 )
 
+    @qubes.events.handler("property-set:netvm")
+    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
+        """Replaces the current NetVM with a new one and fires
+        net-domain-connect event
+        """
+        # pylint: disable=unused-argument
+        oldvalue_running = oldvalue is not None and oldvalue.is_running()
         deferred_from = self.features.get("deferred-netvm-original", None)
         if self.is_paused():
             if deferred_from is None:
                 self.features["deferred-netvm-original"] = getattr(
                     oldvalue, "name", ""
                 )
-            return
-
-        # don't check oldvalue, because it's missing if it was default
-        if deferred_from is None:
-            if self.netvm is None:
-                return
-            if not (self.is_running() and self.netvm.is_running()):
-                return
-
-        self.detach_network()
+        elif self.is_running() and (
+            deferred_from is not None or oldvalue_running
+        ):
+            self.detach_network()
 
-    @qubes.events.handler("property-set:netvm")
-    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
-        """Replaces the current NetVM with a new one and fires
-        net-domain-connect event
-        """
-        # pylint: disable=unused-argument
-        if oldvalue is not None and oldvalue.is_running():
+        if oldvalue_running:
             oldvalue.reload_connected_ips()
 
         if newvalue is None:
```

## qubes/app.py on the #1044 branch: the two default_netvm loops

```python
    @qubes.events.handler(
        "property-pre-set:default_netvm", "property-pre-reset:default_netvm"
    )
    def on_property_pre_set_default_netvm(
        self, event, name, newvalue=None, oldvalue=None
    ):
        # pylint: disable=unused-argument,invalid-name
        # on reset, newvalue is not given: the default is None
        for vm in self.domains:
            if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
                # Use pre-set event instead of pre-reset, so it can get both
                # old and new values, and perform necessary checks.
                vm.fire_event(
                    "property-pre-set:netvm",
                    pre_event=True,
                    name="netvm",
                    newvalue=newvalue,
                    oldvalue=oldvalue,
                )

    @qubes.events.handler(
        "property-set:default_netvm", "property-reset:default_netvm"
    )
    def on_property_set_default_netvm(
        self, event, name, newvalue=None, oldvalue=None
    ):
        # pylint: disable=unused-argument
        for vm in self.domains:
            if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
                # fire property-reset:netvm as it is responsible for resetting
                # netvm to its default value
                vm.fire_event(
                    "property-reset:netvm", name="netvm", oldvalue=oldvalue
                )

    @qubes.events.handler(```

## qubes/vm/mix/net.py on the #1044 branch: shutdown/start loops, apply_deferred_netvm, attach/detach, handlers

```python
    @qubes.events.handler("domain-shutdown")
    def on_domain_shutdown_net(self, event, **kwargs):
        """Cleanup network interfaces of connected, running VMs.

        This will allow re-reconnecting them cleanly later.
        """
        # pylint: disable=unused-argument
        deferred_from = self.features.get("deferred-netvm-original", None)
        if deferred_from is not None:
            del self.features["deferred-netvm-original"]
        for vm in self.connected_vms:
            if not vm.is_running():
                continue
            try:
                vm.detach_network()
            except (qubes.exc.QubesException, libvirt.libvirtError):
                # ignore errors
                pass

    @qubes.events.handler("domain-start")
    async def on_domain_started_net(self, event, **kwargs):
        """Connect this domain to its downstream domains. Also reload firewall
        in its netvm.

        This is needed when starting netvm *after* its connected domains.
        """  # pylint: disable=unused-argument

        if self.netvm:
            self.netvm.reload_firewall_for_vm(self)  # pylint: disable=no-member

        if not self.provides_network:
            return

        for vm in self.connected_vms:
            if not vm.is_running() or vm.is_paused():
                continue
            vm.log.info("Attaching network")
            try:
                deferred_from = vm.features.get("deferred-netvm-original", None)
                if deferred_from is not None:
                    await vm.apply_deferred_netvm()
                else:
                    vm.attach_network()
            except (qubes.exc.QubesException, libvirt.libvirtError):
                vm.log.warning("Cannot attach network", exc_info=1)

    async def apply_deferred_netvm(self):
        """Apply deferred netvm changes in case qube could not apply it at the
        time it was requested."""
        if getattr(self, "is_preload", False):
            # Networking of preloaded disposable must be done when it is being
            # marked as used, so we guarantee that it finishes before the user
            # can use the disposable.
            return
        deferred_from = self.features.get("deferred-netvm-original", None)
        if deferred_from is None:
            return
        oldvalue = None
        if deferred_from in self.app.domains:
            oldvalue = self.app.domains[deferred_from]
        if self.netvm and not self.netvm.is_running():
            # Too early to create routing table. Happens when shutting down
            # netvm and not starting it before attempting to use the client.
            # This function will be called again by domain-start of the netvm.
            return
        self.fire_event(
            "property-pre-set:netvm",
            pre_event=True,
            name="netvm",
            newvalue=self.netvm,
            oldvalue=oldvalue,
        )
        self.fire_event(
            "property-set:netvm",
            name="netvm",
            newvalue=self.netvm,
            oldvalue=oldvalue,
        )
        del self.features["deferred-netvm-original"]
        # Guarantee that uplink has been concluded (established or absent).
        await asyncio.wait_for(
            self.run_service_for_stdio(
                "qubes.WaitForNetworkUplink", user="root"
            ),
            timeout=10,
        )

    @qubes.events.handler("domain-unpaused")
    async def on_domain_unpaused_net(
        self, event, **kwargs
    ):  # pylint: disable=unused-argument
        """Check for deferred netvm changes in case qube was paused while
        changes happened."""
        if not self.is_fully_usable():
            return
        await self.apply_deferred_netvm()

    @qubes.events.handler("domain-pre-shutdown")
    def on_domain_pre_shutdown(self, event, force=False):
        """Checks before NetVM shutdown if any connected domains are running.
        If `force` is `True` tries to detach network interfaces of connected
        vms
        """  # pylint: disable=unused-argument
        if not self.provides_network:
            return

        connected_vms = [
            vm
            for vm in self.connected_vms
            if vm.is_running() and not getattr(vm, "is_preload", False)
        ]
        if connected_vms and not force:
            raise qubes.exc.QubesVMInUseError(
                self,
                "There are other VMs connected to this VM: {}".format(
                    ", ".join(vm.name for vm in connected_vms)
                ),
            )

    def attach_network(self):
        """Attach network in this machine to it's netvm."""

        if not self.is_running():
            raise qubes.exc.QubesVMNotRunningError(self)
        if self.netvm is None:
            raise qubes.exc.QubesVMError(
                self, "netvm should not be {}".format(self.netvm)
            )

        if not self.netvm.is_running():  # pylint: disable=no-member
            # pylint: disable=no-member
            self.log.info("Starting NetVM ({0})".format(self.netvm.name))
            self.netvm.start()

        self.netvm.set_mapped_ip_info_for_vm(self)

        if self.is_paused():
            self.log.warning(
                "Deferred attaching libvirt net device because qube is paused"
            )
            return
        self.libvirt_domain.attachDevice(
            self.app.env.get_template("libvirt/devices/net.xml").render(vm=self)
        )

    def detach_network(self):
        """Detach machine from it's netvm"""

        if not self.is_running():
            raise qubes.exc.QubesVMNotRunningError(self)
        deferred_from = self.features.get("deferred-netvm-original", None)

        # Properties extracted from libvirt_domain to support deferred netvm.
        root = lxml.etree.fromstring(self.libvirt_domain.XMLDesc())
        eth = root.find(".//interface[@type='ethernet']")

        if self.is_paused():
            self.log.warning(
                "Deferred detaching libvirt net device because qube is paused"
            )
            if deferred_from is not None or eth is None:
                return
            backend = eth.find("backenddomain")
            if backend is None:
                return
            backend_name = backend.get("name")
            if backend_name not in self.app.domains:
                return
            self.features["deferred-netvm-original"] = str(backend_name)
            return

        if eth is None:
            return
        self.libvirt_domain.detachDevice(lxml.etree.tostring(eth).decode())

    def is_networked(self):
        """Check whether this VM can reach network (firewall notwithstanding).

        :returns: :py:obj:`True` if is machine can reach network, \
            :py:obj:`False` otherwise.
        :rtype: bool
        """

        if self.provides_network:
            return True

        return self.netvm is not None

    def reload_firewall_for_vm(self, vm):
        """Reload the firewall rules for the vm"""
        if not self.is_running():
            return
    # ...
    @qubes.events.handler("property-pre-reset:netvm")
    def on_property_pre_reset_netvm(self, event, name, oldvalue=None):
        """Sets the NetVM to default NetVM"""
        # pylint: disable=unused-argument
        # we are changing to default netvm
        newvalue = type(self).netvm.get_default(self)
        # check for netvm loop
        _setter_netvm(self, type(self).netvm, newvalue)
        if newvalue == oldvalue:
            return
        self.fire_event(
            "property-pre-set:netvm",
            pre_event=True,
            name="netvm",
            newvalue=newvalue,
            oldvalue=oldvalue,
        )

    @qubes.events.handler("property-reset:netvm")
    def on_property_reset_netvm(self, event, name, oldvalue=None):
        """Sets the NetVM to default NetVM"""
        # pylint: disable=unused-argument
        # we are changing to default netvm
        newvalue = self.netvm
        if newvalue == oldvalue:
            return
        self.fire_event(
            "property-set:netvm",
            name="netvm",
            newvalue=newvalue,
            oldvalue=oldvalue,
        )

    @qubes.events.handler("property-pre-set:netvm")
    def on_property_pre_set_netvm(self, event, name, newvalue, oldvalue=None):
        """Run sanity checks before setting a new NetVM"""
        # pylint: disable=unused-argument
        if newvalue is not None:
            if (
                not self.app.vmm.offline_mode
                and self.is_running()
                and not newvalue.is_running()
            ):
                raise qubes.exc.QubesVMNotStartedError(
                    newvalue,
                    "Cannot dynamically attach to stopped qube {!s}".format(
                        newvalue
                    ),
                )

    @qubes.events.handler("property-set:netvm")
    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
        """Replaces the current NetVM with a new one and fires
        net-domain-connect event
        """
        # pylint: disable=unused-argument
        oldvalue_running = oldvalue is not None and oldvalue.is_running()
        deferred_from = self.features.get("deferred-netvm-original", None)
        if self.is_paused():
            if deferred_from is None:
                self.features["deferred-netvm-original"] = getattr(
                    oldvalue, "name", ""
                )
        elif self.is_running() and (
            deferred_from is not None or oldvalue_running
        ):
            self.detach_network()

        if oldvalue_running:
            oldvalue.reload_connected_ips()

        if newvalue is None:
            return

        if newvalue.is_running():
            newvalue.reload_connected_ips()

        if self.is_running():
            # refresh only network-related entries to avoid resetting
            # unrelated QubesDB entries such as keyboard layout
            self.update_qdb_netvm_entries()
            if not self.is_paused():
                self.attach_network()```

## qubes/__init__.py property.__set__ (value stored before property-set fires)

```python
    def __set__(self, instance, value):
        self._enforce_write_once(instance)

        if value is self.__class__.DEFAULT:
            self.__delete__(instance)
            return

        try:
            if instance.events_enabled:
                oldvalue = getattr(instance, self.__name__)
                has_oldvalue = True
            else:
                has_oldvalue = False
        except AttributeError:
            has_oldvalue = False

        if self._setter is not None:
            value = self._setter(instance, self, value)
        if self.type not in (None, type(value)):
            value = self.type(value)

        if has_oldvalue:
            instance.fire_event(
                "property-pre-set:" + self.__name__,
                pre_event=True,
                name=self.__name__,
                newvalue=value,
                oldvalue=oldvalue,  # pylint: disable=possibly-used-before-assignment
            )
        else:
            instance.fire_event(
                "property-pre-set:" + self.__name__,
                pre_event=True,
                name=self.__name__,
                newvalue=value,
            )

        instance._property_init(self, value)  # pylint: disable=protected-access

        if has_oldvalue:
            instance.fire_event(
                "property-set:" + self.__name__,
                name=self.__name__,
                newvalue=value,
                oldvalue=oldvalue,
            )
        else:
            instance.fire_event(
                "property-set:" + self.__name__,
                name=self.__name__,
                newvalue=value,
            )```

## qubes/api/admin.py _property_set (save only after setattr returns)

```python
    def _property_set(self, dest, untrusted_payload):
        if self.arg not in dest.property_list():
            raise qubes.exc.QubesNoSuchPropertyError(dest, self.arg)

        property_def = dest.property_get_def(self.arg)
        newvalue = property_def.sanitize(untrusted_newvalue=untrusted_payload)

        self.fire_event_for_permission(newvalue=newvalue)

        setattr(dest, self.arg, newvalue)
        self.app.save()```

## qubes/storage/__init__.py Storage.remove (per-item catch and log)

```python
    async def remove(self):
        """Remove all the volumes.

        Errors on removal are catched and logged.
        """
        results = []
        try:
            await self.stop()
        except (IOError, OSError, subprocess.SubprocessError):
            self.vm.log.exception(
                "Failed to stop some volume, continuing anyway"
            )
        for vol in self.vm.volumes.values():
            self.log.info("Removing volume %s: %s" % (vol.name, vol.vid))
            try:
                results.append(vol.remove())
            except (IOError, OSError):
                self.vm.log.exception("Failed to remove volume %s", vol.name)
        try:
            await qubes.utils.void_coros_maybe(results)
        except (IOError, OSError):
            self.vm.log.exception("Failed to remove some volume")```

## Our open #1042 (net.py part of its diff; block_in_netvm after detach in pre-set)

```diff
diff --git a/qubes/vm/mix/net.py b/qubes/vm/mix/net.py
index 8fabb0709..da738f903 100644
--- a/qubes/vm/mix/net.py
+++ b/qubes/vm/mix/net.py
@@ -324,6 +324,7 @@ def on_domain_shutdown_net(self, event, **kwargs):
             except (qubes.exc.QubesException, libvirt.libvirtError):
                 # ignore errors
                 pass
+        self.block_in_netvm()
 
     @qubes.events.handler("domain-start")
     async def on_domain_started_net(self, event, **kwargs):
@@ -499,8 +500,28 @@ def is_networked(self):
 
         return self.netvm is not None
 
-    def reload_firewall_for_vm(self, vm):
-        """Reload the firewall rules for the vm"""
+    def block_in_netvm(self):
+        """Replace the firewall rules of this VM in its netvm with a drop-all
+        rule set.
+
+        QubesDB errors are only logged: the netvm may be shutting down too.
+        """
+        import qubesdb  # pylint: disable=import-error
+
+        if self.netvm is None:
+            return
+        try:
+            if self.netvm.untrusted_qdb is not None:
+                self.netvm.reload_firewall_for_vm(self, attached=False)
+        except qubesdb.Error as e:
+            self.log.warning("Cannot block traffic in netvm: %s", e)
+
+    def reload_firewall_for_vm(self, vm, attached=True):
+        """Reload the firewall rules for the vm
+
+        :param bool attached: :py:obj:`False` when the vm stops or leaves \
+            this netvm: write a drop-all rule set instead of its rules
+        """
         if not self.is_running():
             return
 
@@ -508,14 +529,24 @@ def reload_firewall_for_vm(self, vm):
             ip = vm.ip6 if addr_family == 6 else vm.ip
             if ip is None:
                 continue
+            if not attached and any(
+                other is not vm
+                and ip in (other.ip, other.ip6)
+                and other.is_running()
+                for other in self.connected_vms
+            ):
+                # another running qube has this address, keep its rules
+                continue
             base_dir = "/qubes-firewall/{}/".format(ip)
             # remove old entries if any (but don't touch base empty entry - it
             # would trigger reload right away
             self.untrusted_qdb.rm(base_dir)
             # write new rules
-            for key, value in vm.firewall.qdb_entries(
-                addr_family=addr_family
-            ).items():
+            if attached:
+                entries = vm.firewall.qdb_entries(addr_family=addr_family)
+            else:
+                entries = {"policy": "drop"}
+            for key, value in entries.items():
                 self.untrusted_qdb.write(base_dir + key, value)
             # signal its done
             self.untrusted_qdb.write(base_dir[:-1], "")
@@ -616,6 +647,8 @@ def on_property_pre_set_netvm(self, event, name, newvalue, oldvalue=None):
                 self.features["deferred-netvm-original"] = getattr(
                     oldvalue, "name", ""
                 )
+            if newvalue != self.netvm:
+                self.block_in_netvm()
             return
 
         # don't check oldvalue, because it's missing if it was default
@@ -626,6 +659,9 @@ def on_property_pre_set_netvm(self, event, name, newvalue, oldvalue=None):
                 return
 
         self.detach_network()
+        # self.netvm is already the new netvm when a deferred change is applied
+        if newvalue != self.netvm:
+            self.block_in_netvm()
 
     @qubes.events.handler("property-set:netvm")
     def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):```

## Net qube side (qubes-core-agent-linux): antispoof is per vif, set at vif online; /connected-ips only drops that address on non-vif interfaces

```
#!/usr/sbin/nft -f
table ip qubes {
   set downstream {
      type ipv4_addr
   }

   set allowed {
      type ifname . ipv4_addr
   }

   chain prerouting {
      type filter hook prerouting priority raw; policy accept;
      iifgroup 2 goto antispoof
      ip saddr @downstream counter drop
   }

   chain antispoof {
      iifname . ip saddr @allowed accept
      counter drop
   }
}

    def update_connected_ips(self, family):
        family_name = ('ip6' if family == 6 else 'ip')
        table = 'qubes-firewall'

        nft_input = (
            'flush chain {family_name} {table} prerouting\n'
            'flush chain {family_name} {table} postrouting\n'
        ).format(family_name=family_name, table=table)

        ips = self.get_connected_ips(family)
        if ips:
            addr = '{' + ', '.join(ips) + '}'
            irule = 'iifname != "vif*" {family_name} saddr {addr} drop\n'.format(
                family_name=family_name, addr=addr)
            orule = 'oifname != "vif*" {family_name} daddr {addr} drop\n'.format(
                family_name=family_name, addr=addr)

            nft_input += (```
