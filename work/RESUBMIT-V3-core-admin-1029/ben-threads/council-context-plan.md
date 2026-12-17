# Context for the plan council: QubesOS/qubes-core-admin#1029 review threads

## The #1029 thread (review comments and issue comments, in time order; bot comments left out)

--- 2026-12-16T13:54:05Z issue-comment @ben-grande
> The real fix belongs in libxl and the stubdomain.

Interested in doing that?

--- 2026-12-16T13:58:02Z inline @ben-grande qubes/vm/mix/net.py:622
`detach_network` at the end. Does checking it here blocks switching netvm of any HVM?

--- 2026-12-16T13:59:28Z inline @ben-grande qubes/app.py:2052
Why? It is already being called inside `pre-set` event in `vm/mix/net.py`.

--- 2026-12-16T14:53:43Z inline @faycalbaklouti qubes/app.py:2052
The second loop fires `property-pre-set:netvm` per qube. Since the handler ends with `detach_network()`, a later qube could refuse after earlier ones had already detached. The refusal leaves `default_netvm` unchanged, so `on_property_set_default_netvm()` never runs and those qubes stay disconnected. The first loop checks all qubes before detaching any. Without those three lines, the new app test fails because `detach_network()` is called twice. The `pre-set` check covers direct `netvm` changes and has no side effects when repeated.

Written with AI assistance (code read and the unit test run by Claude Opus 5.5, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).


--- 2026-12-16T14:53:55Z inline @faycalbaklouti qubes/vm/mix/net.py:622
No, only an HVM still using the emulated card. It blocks a running qube only if its stubdomain still lists an interface under `device/vif` in xenstore. PV and PVH qubes have no stubdomain, so they never reach the xenstore read. PV network drivers unplug the emulated card at boot. On `DEVICE_DELETED`, the Linux stubdomain removes the interface, leaving `device/vif` empty so the running HVM can switch netvm. In a live test, PV, PVH and PV-driver HVM qubes changed netvm. Only the HVM booted with `module_blacklist=xen_netfront` was refused. Checking first rejects the change before setting `deferred-netvm-original` or calling `detach_network()`.

Written with AI assistance (code and test records checked by Claude Opus 5.5, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).


--- 2026-12-16T15:00:37Z inline @ben-grande qubes/vm/mix/net.py:622
This behavior of unplugging at boot should be included in the commit message. Also, please write integration tests for normal HVM and for Windows HVM.

--- 2026-12-16T15:13:08Z inline @ben-grande qubes/app.py:2052
I am trying to understand this response. What you mean is that you are moving part of the `pre-set` check earlier because the `pre-set` has `detach_network`, and if some qube fails on `pre-set`, it could stop loading for other qubes. But the new function is not theonly possible failure/rejection on `pre-set`, there is also the `QubesVMNotStartedError` if the new netvm is not running.

Can you try to move the `detach_network` to `property-set:netvm` instead? One of the reasons the deferred feature is being set on `pre-set` is because `detach_network` is there, if it could be moved to `set`, we'd have less of such issues.

--- 2026-12-16T15:27:36Z issue-comment @marmarek
> The real fix belongs in libxl and the stubdomain.

I would insist on a proper fix here. Preferably also sent upstream (but parallel PR to our repo is okay too).

--- 2026-12-16T17:34:29Z issue-comment @faycalbaklouti
> > The real fix belongs in libxl and the stubdomain.
> 
> I would insist on a proper fix here. Preferably also sent upstream (but parallel PR to our repo is okay too).

@marmarek Xen upstream needs DCO sign-off which my agent or myself can't provide (anonymous) so I'll have it draft patches but then someone needs to DCO signoff

--- 2026-12-16T23:03:30Z issue-comment @faycalbaklouti
The fix is in two PRs. https://github.com/QubesOS/qubes-vmm-xen/pull/231 carries a libxl patch, written for upstream Xen without a Signed-off-by, that removes and adds the vif of the stubdomain together with the guest's vif on NIC hotplug. https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78 makes the Linux stubdomain bridge a vif that arrives after boot and drop it when no emulated NIC needs it. I ran the issue's Linux reproducer on bare-metal Qubes OS 4.3.2. After switching net qubes on stock packages, the old net qube received 20 packets from the running HVM in 20 s and the new one received none. With both changes, the old received 0 and the new 20. Traffic stopped on `netvm none`. PV, PVH and PV-driver HVM qubes still switch as before.

Once the two land, this PR can close. Should we keep its refusal until then, so a running HVM with only an emulated NIC gets an error instead of silently staying on the old net qube? Ben's inline requests (integration tests and moving `detach_network` to `property-set:netvm`) concern that refusal, so I'll wait for your decision.

Written with AI assistance (patches and test scripts by Claude Fable 5.1, reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).


## #1029 diff (head 5d9c809f)

```diff
diff --git a/qubes/app.py b/qubes/app.py
index f1c806e9e..ee5cacdca 100644
--- a/qubes/app.py
+++ b/qubes/app.py
@@ -2042,18 +2042,25 @@ def on_property_pre_set_default_netvm(
     ):
         # pylint: disable=unused-argument,invalid-name
         # on reset, newvalue is not given: the default is None
-        for vm in self.domains:
-            if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
-                # Use pre-set event instead of pre-reset, so it can get both
-                # old and new values, and perform necessary actions.
-                # Especially, it needs to detach old netvm.
-                vm.fire_event(
-                    "property-pre-set:netvm",
-                    pre_event=True,
-                    name="netvm",
-                    newvalue=newvalue,
-                    oldvalue=oldvalue,
-                )
+        vms = [
+            vm
+            for vm in self.domains
+            if hasattr(vm, "netvm") and vm.property_is_default("netvm")
+        ]
+        # refuse before the first qube is detached
+        for vm in vms:
+            vm.check_emulated_nic_netvm_change(newvalue)
+        for vm in vms:
+            # Use pre-set event instead of pre-reset, so it can get both
+            # old and new values, and perform necessary actions.
+            # Especially, it needs to detach old netvm.
+            vm.fire_event(
+                "property-pre-set:netvm",
+                pre_event=True,
+                name="netvm",
+                newvalue=newvalue,
+                oldvalue=oldvalue,
+            )
 
     @qubes.events.handler(
         "property-set:default_netvm", "property-reset:default_netvm"
diff --git a/qubes/tests/app.py b/qubes/tests/app.py
index 1b66fe222..2b2c38350 100644
--- a/qubes/tests/app.py
+++ b/qubes/tests/app.py
@@ -1504,6 +1504,39 @@ def test_209_default_netvm_reset(self):
 
         self.app.default_netvm = None
 
+    def test_210_default_netvm_change_emulated_nic(self):
+        netvm = self.app.add_new_vm(
+            "AppVM",
+            name="netvm1",
+            template=self.template,
+            label="red",
+            provides_network=True,
+            netvm=None,
+        )
+        self.app.default_netvm = netvm
+        self.appvm.virt_mode = "hvm"
+        with (
+            mock.patch.object(self.app, "vmm", offline_mode=False) as mock_vmm,
+            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
+            mock.patch(
+                "qubes.vm.mix.net.NetVMMixin.detach_network"
+            ) as mock_detach,
+        ):
+            # the stubdomain, and its network interface
+            mock_vmm.xs.read.return_value = b"5"
+            mock_vmm.xs.ls.side_effect = lambda _, path: (
+                ["0"] if path == "/local/domain/5/device/vif" else None
+            )
+            with self.assertRaises(qubes.exc.QubesVMNotHaltedError):
+                self.app.default_netvm = None
+            with self.assertRaises(qubes.exc.QubesVMNotHaltedError):
+                del self.app.default_netvm
+            # the other qubes on the default netvm stay attached
+            mock_detach.assert_not_called()
+        self.assertIs(self.app.default_netvm, netvm)
+
+        self.app.default_netvm = None
+
     def test_300_preload_default_dispvm(self):
         """Fire event for new setting from no previous one."""
         self.appvm.features["preload-dispvm-max"] = "1"
diff --git a/qubes/tests/vm/mix/net.py b/qubes/tests/vm/mix/net.py
index 9b1f8916e..2136b58d3 100644
--- a/qubes/tests/vm/mix/net.py
+++ b/qubes/tests/vm/mix/net.py
@@ -329,6 +329,40 @@ def test_146_netvm_defer(self):
             vm.is_preload = False
             del vm.features["deferred-netvm-original"]
 
+    def test_147_netvm_change_emulated_nic(self):
+        vm = self.get_vm(virt_mode="hvm")
+        self.setup_netvms(vm)
+        vifs = {"/local/domain/5/device/vif": ["0"]}
+        with (
+            patch.object(vm.app, "vmm", offline_mode=False) as mock_vmm,
+            patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
+            patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
+            patch("qubes.vm.mix.net.NetVMMixin.detach_network") as mock_detach,
+            patch("qubes.vm.qubesvm.QubesVM.update_qdb_netvm_entries"),
+        ):
+            # the stubdomain, and its network interface
+            mock_vmm.xs.read.return_value = b"5"
+            mock_vmm.xs.ls.side_effect = lambda _, path: vifs.get(path)
+            for netvm in (self.netvm2, None):
+                with self.subTest(netvm=netvm):
+                    with self.assertRaises(qubes.exc.QubesVMNotHaltedError):
+                        vm.netvm = netvm
+            mock_detach.assert_not_called()
+            self.assertIs(vm.netvm, self.netvm1)
+
+            # the netvm it already has is not a change
+            vm.netvm = self.netvm1
+
+            # once the qube is shut down
+            with patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: False):
+                vm.netvm = self.netvm2
+            self.assertIs(vm.netvm, self.netvm2)
+
+            # the guest's PV drivers unplugged the emulated card
+            vifs["/local/domain/5/device/vif"] = []
+            vm.netvm = self.netvm1
+            self.assertIs(vm.netvm, self.netvm1)
+
     def test_150_ip(self):
         vm = self.get_vm()
         self.setup_netvms(vm)
diff --git a/qubes/vm/mix/net.py b/qubes/vm/mix/net.py
index 8fabb0709..c15c49d9c 100644
--- a/qubes/vm/mix/net.py
+++ b/qubes/vm/mix/net.py
@@ -593,10 +593,33 @@ def on_property_reset_netvm(self, event, name, oldvalue=None):
             oldvalue=oldvalue,
         )
 
+    def check_emulated_nic_netvm_change(self, newvalue):
+        """Refuse a netvm change while the stubdomain has a network interface.
+
+        That interface backs the network card emulated for an HVM, and it
+        stays connected to the old netvm. The Linux stubdomain removes it
+        when the guest's PV drivers unplug the emulated card.
+        """
+        if (
+            newvalue != self.netvm
+            and self.is_running()
+            and self.stubdom_xid != -1
+            and self.app.vmm.xs.ls(
+                "", "/local/domain/{}/device/vif".format(self.stubdom_xid)
+            )
+        ):
+            raise qubes.exc.QubesVMNotHaltedError(
+                self,
+                "Cannot change netvm of {!s} until it is shut down: its "
+                "emulated network card would stay connected to the old "
+                "netvm".format(self),
+            )
+
     @qubes.events.handler("property-pre-set:netvm")
     def on_property_pre_set_netvm(self, event, name, newvalue, oldvalue=None):
         """Run sanity checks before setting a new NetVM"""
         # pylint: disable=unused-argument
+        self.check_emulated_nic_netvm_change(newvalue)
         if newvalue is not None:
             if (
                 not self.app.vmm.offline_mode

```

## qubes/vm/mix/net.py on main fb2b66d8, lines 563-660

```python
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

        deferred_from = self.features.get("deferred-netvm-original", None)
        if self.is_paused():
            if deferred_from is None:
                self.features["deferred-netvm-original"] = getattr(
                    oldvalue, "name", ""
                )
            return

        # don't check oldvalue, because it's missing if it was default
        if deferred_from is None:
            if self.netvm is None:
                return
            if not (self.is_running() and self.netvm.is_running()):
                return

        self.detach_network()

    @qubes.events.handler("property-set:netvm")
    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
        """Replaces the current NetVM with a new one and fires
        net-domain-connect event
        """
        # pylint: disable=unused-argument
        if oldvalue is not None and oldvalue.is_running():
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
                self.attach_network()

            newvalue.fire_event("net-domain-connect", vm=self)

    @qubes.events.handler("net-domain-connect")
    def on_net_domain_connect(self, event, vm):
        """Reloads the firewall config for vm"""
        # pylint: disable=unused-argument
        self.reload_firewall_for_vm(vm)

```

## qubes/app.py on main fb2b66d8, default_netvm handlers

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
                # old and new values, and perform necessary actions.
                # Especially, it needs to detach old netvm.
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
```

## QubesOS/qubes-vmm-xen#231 diff (head 13c2c99c)

```diff
diff --git a/0631-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hot.patch b/0631-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hot.patch
new file mode 100644
index 00000000..719f4428
--- /dev/null
+++ b/0631-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hot.patch
@@ -0,0 +1,397 @@
+From 3aaee1f35c732097d0368450df66a7e5878efc51 Mon Sep 17 00:00:00 2001
+From: faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>
+Date: Wed, 16 Dec 2026 19:14:50 +0000
+Subject: [PATCH] libxl: add and remove the stubdomain's vif on NIC hotplug
+
+An HVM using an emulated NIC in a stubdomain can keep sending through
+its old backend after a live backend change.  The emulated NIC sends
+through the vif of the stubdomain.  libxl creates that vif only when
+it starts the stubdomain, and hotplug updates only the guest's vif.
+Qubes OS hits this when the user changes the net qube of a running HVM
+whose guest drives the emulated NIC (guests that unplug it at boot use
+their PV vif instead):
+https://github.com/QubesOS/qubes-issues/issues/6829
+
+Remove the matching stubdomain vif, looked up in xenstore, before the
+guest's vif.  On a hotplug add, copy the NIC to the stubdomain after
+libxl assigns the guest's devid, replacing any vif an older toolstack
+left at that devid.  The stubdomain's operations do not update the
+JSON config, since a stubdomain has none of its own.  If adding the
+stubdomain vif fails, try to remove the vifs this operation created
+and return the original error.  Domain creation and destruction are
+unchanged.
+---
+No Signed-off-by: this patch was written with AI assistance by an
+anonymous contributor who cannot certify the Developer's Certificate of
+Origin.  A maintainer who takes it over needs to review it and add their
+own Signed-off-by before it goes to xen-devel.
+
+ tools/libs/light/libxl_dm.c       |  21 ++-
+ tools/libs/light/libxl_internal.h |   7 +
+ tools/libs/light/libxl_nic.c      | 278 +++++++++++++++++++++++++++++-
+ 3 files changed, 297 insertions(+), 9 deletions(-)
+
+diff --git a/tools/libs/light/libxl_dm.c b/tools/libs/light/libxl_dm.c
+index ff8ddee..9257090 100644
+--- a/tools/libs/light/libxl_dm.c
++++ b/tools/libs/light/libxl_dm.c
+@@ -2089,6 +2089,17 @@ static int libxl__build_device_model_args(libxl__gc *gc,
+     }
+ }
+ 
++void libxl__dm_vif_from_hvm_guest_nic(libxl__gc *gc,
++                                      const libxl_device_nic *guest_nic,
++                                      libxl_device_nic *dm_nic_r)
++{
++    *dm_nic_r = *guest_nic;
++    dm_nic_r->nictype = LIBXL_NIC_TYPE_VIF;
++    if (dm_nic_r->ifname)
++        dm_nic_r->ifname = GCSPRINTF("%s" TAP_DEVICE_SUFFIX,
++                                     dm_nic_r->ifname);
++}
++
+ static void libxl__dm_vifs_from_hvm_guest_config(libxl__gc *gc,
+                                     libxl_domain_config * const guest_config,
+                                     libxl_domain_config *dm_config)
+@@ -2097,13 +2108,9 @@ static void libxl__dm_vifs_from_hvm_guest_config(libxl__gc *gc,
+ 
+     GCNEW_ARRAY(dm_config->nics, nr);
+ 
+-    for (i=0; i<nr; i++) {
+-        dm_config->nics[i] = guest_config->nics[i];
+-        dm_config->nics[i].nictype = LIBXL_NIC_TYPE_VIF;
+-        if (dm_config->nics[i].ifname)
+-            dm_config->nics[i].ifname = GCSPRINTF("%s" TAP_DEVICE_SUFFIX,
+-                                                  dm_config->nics[i].ifname);
+-    }
++    for (i=0; i<nr; i++)
++        libxl__dm_vif_from_hvm_guest_nic(gc, &guest_config->nics[i],
++                                         &dm_config->nics[i]);
+ 
+     dm_config->num_nics = nr;
+ }
+diff --git a/tools/libs/light/libxl_internal.h b/tools/libs/light/libxl_internal.h
+index 96d14f5..0ee2078 100644
+--- a/tools/libs/light/libxl_internal.h
++++ b/tools/libs/light/libxl_internal.h
+@@ -3035,6 +3035,9 @@ _hidden void libxl__initiate_device_generic_remove(libxl__egc *egc,
+ _hidden void libxl__initiate_device_usbctrl_remove(libxl__egc *egc,
+                                                    libxl__ao_device *aodev);
+ 
++_hidden void libxl__initiate_device_nic_remove(libxl__egc *egc,
++                                               libxl__ao_device *aodev);
++
+ /*
+  * libxl__get_hotplug_script_info returns the args and env that should
+  * be passed to the hotplug script for the requested device.
+@@ -4187,6 +4190,10 @@ typedef struct {
+ 
+ _hidden void libxl__spawn_stub_dm(libxl__egc *egc, libxl__stub_dm_spawn_state*);
+ 
++/* The stubdomain's vif that carries the guest's emulated NIC traffic */
++_hidden void libxl__dm_vif_from_hvm_guest_nic(libxl__gc *gc,
++    const libxl_device_nic *guest_nic, libxl_device_nic *dm_nic_r);
++
+ _hidden char *libxl__stub_dm_name(libxl__gc *gc, const char * guest_name);
+ 
+ /* Qdisk backend launch helpers */
+diff --git a/tools/libs/light/libxl_nic.c b/tools/libs/light/libxl_nic.c
+index 300a96a..ed8d5c6 100644
+--- a/tools/libs/light/libxl_nic.c
++++ b/tools/libs/light/libxl_nic.c
+@@ -268,11 +268,285 @@ static int libxl__set_xenstore_nic(libxl__gc *gc, uint32_t domid,
+     return 0;
+ }
+ 
++/*
++ * An HVM with a stubdomain has two vifs per nic: its own and the
++ * stubdomain's, which carries the traffic of the emulated NIC.  At
++ * domain creation libxl__spawn_stub_dm() makes the stubdomain's copies;
++ * a hotplugged nic gets its copy here, once the guest's vif has its
++ * devid.  A stubdomain vif of that devid left behind by a toolstack
++ * without this code is replaced.  If the stubdomain add fails, try to
++ * remove the vifs created by this operation.
++ */
++typedef struct {
++    libxl__ao_device *aodev;
++    uint32_t dm_domid;
++    const libxl_device_nic *nic;
++    libxl_device_nic dm_nic;
++    libxl__device dm_dev;
++    libxl__ao_device guest_aodev;
++    libxl__ao_device dm_aodev;
++    int rc;
++} nic_add_state;
++
++typedef struct {
++    libxl__ao_device *aodev;
++    libxl__device dm_dev;
++    libxl__ao_device dm_aodev;
++} nic_remove_state;
++
++static void nic_add_stubdom(libxl__egc *egc,
++                            libxl__ao_device *guest_aodev);
++static void nic_add_stubdom_replaced(libxl__egc *egc,
++                                     libxl__ao_device *dm_aodev);
++static void nic_add_stubdom_vif(libxl__egc *egc, nic_add_state *nas);
++static void nic_add_stubdom_done(libxl__egc *egc,
++                                 libxl__ao_device *dm_aodev);
++static void nic_add_undo(libxl__egc *egc, nic_add_state *nas,
++                         libxl__device *dm_dev);
++static void nic_add_undo_dm_done(libxl__egc *egc,
++                                 libxl__ao_device *dm_aodev);
++static void nic_add_undo_guest(libxl__egc *egc, nic_add_state *nas);
++static void nic_add_undone(libxl__egc *egc, libxl__ao_device *dm_aodev);
++static void nic_remove_guest(libxl__egc *egc, libxl__ao_device *dm_aodev);
++static int libxl__device_from_nic(libxl__gc *gc, uint32_t domid,
++                                  libxl_device_nic *nic,
++                                  libxl__device *device);
++
++/*
++ * The stubdomain's vif of the given devid, as it is in xenstore (its
++ * backend may differ from the guest's).  Returns 1 and fills *dev_r, 0
++ * if there is none, or an error.
++ */
++static int nic_stubdom_vif(libxl__gc *gc, uint32_t dm_domid, int devid,
++                           libxl__device *dev_r)
++{
++    libxl__device probe = { .domid = dm_domid, .devid = devid,
++                            .kind = LIBXL__DEVICE_KIND_VIF };
++    libxl_device_nic nic;
++    int rc;
++
++    rc = libxl__device_exists(gc, XBT_NULL, &probe);
++    if (rc <= 0) return rc;
++
++    rc = libxl_devid_to_device_nic(CTX, dm_domid, devid, &nic);
++    if (!rc)
++        rc = libxl__device_from_nic(gc, dm_domid, &nic, dev_r);
++    libxl_device_nic_dispose(&nic);
++    return rc ? rc : 1;
++}
++
++static void nic_remove_vif(libxl__egc *egc, libxl__ao *ao,
++                           libxl__ao_device *aodev, libxl__device *dev,
++                           libxl__force force,
++                           libxl__device_callback *callback)
++{
++    libxl__prepare_ao_device(ao, aodev);
++    aodev->action = LIBXL__DEVICE_ACTION_REMOVE;
++    aodev->dev = dev;
++    aodev->force = force;
++    aodev->callback = callback;
++    libxl__initiate_device_generic_remove(egc, aodev);
++}
++
+ static void libxl__device_nic_add(libxl__egc *egc, uint32_t domid,
+                                   libxl_device_nic *nic,
+                                   libxl__ao_device *aodev)
+ {
+-    libxl__device_add_async(egc, domid, &libxl__nic_devtype, nic, aodev);
++    STATE_AO_GC(aodev->ao);
++    nic_add_state *nas;
++    uint32_t dm_domid;
++
++    dm_domid = aodev->update_json ? libxl_get_stubdom_id(CTX, domid) : 0;
++    if (!dm_domid) {
++        libxl__device_add_async(egc, domid, &libxl__nic_devtype, nic,
++                                aodev);
++        return;
++    }
++
++    GCNEW(nas);
++    nas->aodev = aodev;
++    nas->dm_domid = dm_domid;
++    nas->nic = nic;
++    libxl__prepare_ao_device(ao, &nas->guest_aodev);
++    nas->guest_aodev.update_json = aodev->update_json;
++    nas->guest_aodev.callback = nic_add_stubdom;
++    libxl__device_add_async(egc, domid, &libxl__nic_devtype, nic,
++                            &nas->guest_aodev);
++}
++
++static void nic_add_stubdom(libxl__egc *egc,
++                            libxl__ao_device *guest_aodev)
++{
++    nic_add_state *nas = CONTAINER_OF(guest_aodev, *nas, guest_aodev);
++    STATE_AO_GC(nas->aodev->ao);
++    libxl__force force = { .flag = LIBXL__FORCE_AUTO };
++    int rc;
++
++    nas->aodev->dev = guest_aodev->dev;
++    if (guest_aodev->rc) {
++        nas->aodev->rc = guest_aodev->rc;
++        nas->aodev->callback(egc, nas->aodev);
++        return;
++    }
++
++    libxl__dm_vif_from_hvm_guest_nic(gc, nas->nic, &nas->dm_nic);
++    /* the guest add resolved backend_domid; a name could resolve anew */
++    nas->dm_nic.backend_domname = NULL;
++
++    rc = nic_stubdom_vif(gc, nas->dm_domid, nas->dm_nic.devid,
++                         &nas->dm_dev);
++    if (!rc) {
++        nic_add_stubdom_vif(egc, nas);
++        return;
++    }
++    if (rc < 0) {
++        nas->rc = rc;
++        nic_add_undo(egc, nas, NULL);
++        return;
++    }
++
++    LOGD(WARN, nas->dm_domid,
++         "stubdomain already has vif %d, replacing it", nas->dm_nic.devid);
++    nic_remove_vif(egc, ao, &nas->dm_aodev, &nas->dm_dev, force,
++                   nic_add_stubdom_replaced);
++}
++
++static void nic_add_stubdom_replaced(libxl__egc *egc,
++                                     libxl__ao_device *dm_aodev)
++{
++    nic_add_state *nas = CONTAINER_OF(dm_aodev, *nas, dm_aodev);
++
++    if (dm_aodev->rc) {
++        nas->rc = dm_aodev->rc;
++        nic_add_undo(egc, nas, NULL);
++        return;
++    }
++
++    nic_add_stubdom_vif(egc, nas);
++}
++
++static void nic_add_stubdom_vif(libxl__egc *egc, nic_add_state *nas)
++{
++    STATE_AO_GC(nas->aodev->ao);
++
++    libxl__prepare_ao_device(ao, &nas->dm_aodev);
++    /* a stubdomain's config is derived from its guest's: no file */
++    nas->dm_aodev.update_json = false;
++    nas->dm_aodev.callback = nic_add_stubdom_done;
++    libxl__device_add_async(egc, nas->dm_domid, &libxl__nic_devtype,
++                            &nas->dm_nic, &nas->dm_aodev);
++}
++
++static void nic_add_stubdom_done(libxl__egc *egc,
++                                 libxl__ao_device *dm_aodev)
++{
++    nic_add_state *nas = CONTAINER_OF(dm_aodev, *nas, dm_aodev);
++
++    if (!dm_aodev->rc) {
++        nas->aodev->rc = 0;
++        nas->aodev->callback(egc, nas->aodev);
++        return;
++    }
++
++    nas->rc = dm_aodev->rc;
++    /* dev is set once the xenstore entries exist */
++    nic_add_undo(egc, nas, dm_aodev->dev);
++}
++
++static void nic_add_undo(libxl__egc *egc, nic_add_state *nas,
++                         libxl__device *dm_dev)
++{
++    STATE_AO_GC(nas->aodev->ao);
++    libxl__force force = { .flag = LIBXL__FORCE_AUTO };
++
++    LOGD(ERROR, nas->aodev->dev->domid,
++         "failed to attach stubdomain vif %d (rc %d), removing guest vif",
++         nas->aodev->dev->devid, nas->rc);
++    if (!dm_dev) {
++        nic_add_undo_guest(egc, nas);
++        return;
++    }
++
++    nic_remove_vif(egc, ao, &nas->dm_aodev, dm_dev, force,
++                   nic_add_undo_dm_done);
++}
++
++static void nic_add_undo_dm_done(libxl__egc *egc,
++                                 libxl__ao_device *dm_aodev)
++{
++    nic_add_state *nas = CONTAINER_OF(dm_aodev, *nas, dm_aodev);
++    STATE_AO_GC(nas->aodev->ao);
++
++    if (dm_aodev->rc)
++        LOGD(ERROR, nas->dm_domid,
++             "failed to remove vif %d during rollback, rc %d",
++             dm_aodev->dev->devid, dm_aodev->rc);
++    nic_add_undo_guest(egc, nas);
++}
++
++static void nic_add_undo_guest(libxl__egc *egc, nic_add_state *nas)
++{
++    STATE_AO_GC(nas->aodev->ao);
++    libxl__force force = { .flag = LIBXL__FORCE_AUTO };
++
++    nic_remove_vif(egc, ao, &nas->dm_aodev, nas->aodev->dev, force,
++                   nic_add_undone);
++}
++
++static void nic_add_undone(libxl__egc *egc, libxl__ao_device *dm_aodev)
++{
++    nic_add_state *nas = CONTAINER_OF(dm_aodev, *nas, dm_aodev);
++    STATE_AO_GC(nas->aodev->ao);
++
++    if (dm_aodev->rc)
++        LOGD(ERROR, nas->aodev->dev->domid,
++             "failed to remove vif %d during rollback, rc %d",
++             nas->aodev->dev->devid, dm_aodev->rc);
++    nas->aodev->rc = nas->rc;
++    nas->aodev->callback(egc, nas->aodev);
++}
++
++/* Remove the stubdomain's vif of the same devid, then the guest's */
++void libxl__initiate_device_nic_remove(libxl__egc *egc,
++                                       libxl__ao_device *aodev)
++{
++    STATE_AO_GC(aodev->ao);
++    nic_remove_state *nrs;
++    uint32_t dm_domid = libxl_get_stubdom_id(CTX, aodev->dev->domid);
++    libxl__device dm_dev;
++    int rc = 0;
++
++    if (dm_domid)
++        rc = nic_stubdom_vif(gc, dm_domid, aodev->dev->devid, &dm_dev);
++    if (!rc) {
++        libxl__initiate_device_generic_remove(egc, aodev);
++        return;
++    }
++    if (rc < 0) {
++        aodev->rc = rc;
++        aodev->callback(egc, aodev);
++        return;
++    }
++
++    GCNEW(nrs);
++    nrs->aodev = aodev;
++    nrs->dm_dev = dm_dev;
++    nic_remove_vif(egc, ao, &nrs->dm_aodev, &nrs->dm_dev, aodev->force,
++                   nic_remove_guest);
++}
++
++static void nic_remove_guest(libxl__egc *egc, libxl__ao_device *dm_aodev)
++{
++    nic_remove_state *nrs = CONTAINER_OF(dm_aodev, *nrs, dm_aodev);
++    libxl__ao_device *aodev = nrs->aodev;
++
++    if (dm_aodev->rc) {
++        aodev->rc = dm_aodev->rc;
++        aodev->callback(egc, aodev);
++        return;
++    }
++
++    libxl__initiate_device_generic_remove(egc, aodev);
+ }
+ 
+ static int libxl__nic_from_xenstore(libxl__gc *gc, const char *libxl_path,
+@@ -548,7 +822,7 @@ static LIBXL_DEFINE_DEVICE_FROM_TYPE(nic)
+ LIBXL_DEFINE_DEVID_TO_DEVICE(nic)
+ LIBXL_DEFINE_DEVICE_ADD(nic)
+ LIBXL_DEFINE_DEVICES_ADD(nic)
+-LIBXL_DEFINE_DEVICE_REMOVE(nic)
++LIBXL_DEFINE_DEVICE_REMOVE_CUSTOM(nic)
+ 
+ DEFINE_DEVICE_TYPE_STRUCT(nic, VIF, nics,
+     .update_config = libxl_device_nic_update_config,
diff --git a/xen.spec.in b/xen.spec.in
index f9750028..fc1a864b 100644
--- a/xen.spec.in
+++ b/xen.spec.in
@@ -139,6 +139,7 @@ Patch0626: 0626-libxl_pci-Pass-power_mgmt-via-QMP.patch
 Patch0627: 0627-python-avoid-conflicting-_FORTIFY_SOURCE-values.patch
 Patch0628: 0628-libxl-extend-IGD-check.patch
 Patch0629: 0629-libxl-do-not-consider-IGD-VF-a-VGA-passthru.patch
+Patch0631: 0631-libxl-add-and-remove-the-stubdomain-s-vif-on-NIC-hot.patch
 
 # Qubes specific patches
 Patch1000: 1000-Do-not-access-network-during-the-build.patch

```

## QubesOS/qubes-vmm-xen-stubdom-linux#78 diff (head 3d6d8ac7) and its commit messages

```diff
diff --git a/Makefile.stubdom b/Makefile.stubdom
index 33bcf13..f332a75 100644
--- a/Makefile.stubdom
+++ b/Makefile.stubdom
@@ -15,6 +15,7 @@ STUBDOM_DISK_FILE= \
   rootfs/init \
   rootfs/qemu-ifup \
   rootfs/qemu-ifdown \
+  rootfs/vif-ifup \
   helpers/add-fd \
   helpers/vchan-socket-proxy
 
diff --git a/rootfs/gen b/rootfs/gen
index 1bafdbe..3f43d81 100755
--- a/rootfs/gen
+++ b/rootfs/gen
@@ -106,6 +106,8 @@ done
 
 inst "rootfs/qemu-ifup" "/etc/qemu-ifup"
 inst "rootfs/qemu-ifdown" "/etc/qemu-ifdown"
+inst "rootfs/vif-ifup" "/etc/vif-ifup"
+echo "eth[0-9]* 0:0 660 @/etc/vif-ifup \$MDEV" >> "$rootfs_dir"/etc/mdev.conf
 inst "rootfs/init" "/init"
 
 mkdir -p "$rootfs_dir"/etc/qubes-rpc
diff --git a/rootfs/init b/rootfs/init
index 8a14250..0698f8b 100755
--- a/rootfs/init
+++ b/rootfs/init
@@ -26,8 +26,8 @@ if test -e /bin/qrexec-agent; then
     mkdir -p /var/run/qubes
     USER=root qrexec-agent &
     touch /dev/mdev.log
-    mdev -d
 fi
+mdev -d
 
 # Extract audiovm parameter and remove them from dm_args
 audio_args=$(echo "$dm_args" | sed -n '/^-qubes-audio:/p')
@@ -72,11 +72,8 @@ get_net_arg() {
 }
 
 if test -e /sys/class/net/eth0; then
-    ip link set eth0 address fe:ff:ff:ff:ff:fe
-    ip addr flush eth0
-    ip link set eth0 up
     brctl addbr br0
-    brctl addif br0 eth0
+    /etc/vif-ifup eth0
     ip link set br0 up
     net_dns_0=$(get_net_arg "dns_0")
     net_dns_1=$(get_net_arg "dns_1")
diff --git a/rootfs/qemu-ifdown b/rootfs/qemu-ifdown
index 4b0961e..aaaa81c 100755
--- a/rootfs/qemu-ifdown
+++ b/rootfs/qemu-ifdown
@@ -2,5 +2,6 @@
 
 echo "$0 $*"
 
+touch /tmp/nic0-deleted
 echo vif-0 > /sys/bus/xen/drivers/vif/unbind
 xenstore-rm device/vif/0
diff --git a/rootfs/vif-ifup b/rootfs/vif-ifup
new file mode 100755
index 0000000..cd4a3bf
--- /dev/null
+++ b/rootfs/vif-ifup
@@ -0,0 +1,19 @@
+#!/bin/sh
+
+set -e
+
+# Only the vif of the emulated NIC (nic0) belongs in br0.
+nodename=$(cat "/sys/class/net/$1/device/nodename")
+test "$nodename" = device/vif/0 || exit 0
+
+# Without an emulated NIC to serve (the guest unplugged it, or the qube
+# started without a net qube), the net qube may route the guest's IP to
+# this vif instead of the guest's own: drop it, as on unplug.
+if test -e /tmp/nic0-deleted || ! test -e /sys/class/net/br0; then
+    exec /etc/qemu-ifdown
+fi
+
+ip link set "$1" address fe:ff:ff:ff:ff:fe
+ip addr flush "$1"
+ip link set "$1" up
+brctl addif br0 "$1"

```

[
 "rootfs: run mdev in the standard image too\n\nOnly the full image runs mdev, for USB hotplug. Both images need it to\nbring up a vif that the toolstack adds after boot.",
 "rootfs: bridge a vif that appears after boot\n\nThe companion libxl change replaces both vifs when a running HVM\nchanges net qube. The stubdomain only bridges eth0 at boot. Use the\nsame setup when mdev reports the replacement vif, so the emulated NIC\nfollows the guest to the new net qube.\n\nDrop the new vif if the guest unplugged the emulated NIC or started\nwithout one, as qemu-ifdown does on unplug. Otherwise the net qube may\nprefer the route through the stubdomain over the guest's own vif.\n\nQubesOS/qubes-issues#6829"
]