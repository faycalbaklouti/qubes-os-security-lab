Code for plan round 3. Branch rev-c-1042 on main fb2b66d8: fix 92df3379, tests 8425caef, tree 3d32d322. The previous revision is tree c99659fd (fix 370d5942, tests fe27dd89).

### Diff of the branch against c99659fd (git diff rev-b-1042 rev-c-1042)
diff --git a/qubes/tests/app.py b/qubes/tests/app.py
index 1b66fe22..3e2a772e 100644
--- a/qubes/tests/app.py
+++ b/qubes/tests/app.py
@@ -24,6 +24,7 @@ import os
 import tempfile
 from unittest import mock
 
+import libvirt
 import lxml.etree
 
 import qubes
@@ -1504,6 +1505,45 @@ class TC_90_Qubes(qubes.tests.QubesTestCase):
 
         self.app.default_netvm = None
 
+    def test_213_default_netvm_change_firewall(self):
+        netvm1, netvm2 = [
+            self.app.add_new_vm(
+                "AppVM", name=name, template=self.template, label="red"
+            )
+            for name in ("netvm1", "netvm2")
+        ]
+        for netvm in (netvm1, netvm2):
+            netvm.provides_network = True
+            netvm.netvm = None
+        self.app.default_netvm = netvm1
+        # the template stays on netvm1, with the address of the first qube
+        self.template.netvm = netvm1
+        self.template.ip = self.appvm_alt.ip
+        qdb = netvm1._qdb_connection = TestQubesDB()
+        with (
+            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
+            mock.patch(
+                "qubes.vm.mix.net.NetVMMixin.attach_network", autospec=True
+            ) as attach,
+            mock.patch("qubes.vm.mix.net.NetVMMixin.detach_network"),
+            mock.patch.object(
+                self.template, "is_running", side_effect=libvirt.libvirtError
+            ),
+            self.assertLogs(self.appvm_alt.log, "WARNING"),
+        ):
+            self.app.default_netvm = netvm2
+        # both qubes connected to netvm2, and netvm1 blocks the second one
+        attach.assert_has_calls(
+            [mock.call(self.appvm_alt), mock.call(self.appvm)]
+        )
+        base = "/qubes-firewall/{}".format(self.appvm.ip)
+        self.assertEqual(
+            {k: v for k, v in qdb.data.items() if k.startswith(base)},
+            {base: "", base + "/policy": "drop"},
+        )
+
+        self.app.default_netvm = None
+
     def test_300_preload_default_dispvm(self):
         """Fire event for new setting from no previous one."""
         self.appvm.features["preload-dispvm-max"] = "1"
diff --git a/qubes/tests/vm/mix/net.py b/qubes/tests/vm/mix/net.py
index 72474530..b5a0c9e0 100644
--- a/qubes/tests/vm/mix/net.py
+++ b/qubes/tests/vm/mix/net.py
@@ -338,6 +338,7 @@ class TC_00_NetVMMixin(
         base = "/qubes-firewall/{}".format(vm.ip)
         base6 = "/qubes-firewall/{}".format(vm.ip6)
         dropped = {base: "", base + "/policy": "drop"}
+        dropped_both = {**dropped, base6: "", base6 + "/policy": "drop"}
         rules = {**dropped, base + "/0000": "action=accept"}
 
         def firewall(netvm):
@@ -351,17 +352,13 @@ class TC_00_NetVMMixin(
             patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
             patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
             patch("qubes.vm.mix.net.NetVMMixin.detach_network") as mock_detach,
-            patch("qubes.vm.qubesvm.QubesVM.update_qdb_netvm_entries"),
             patch("qubes.vm.qubesvm.QubesVM.run_service_for_stdio"),
         ):
             self.netvm1.reload_firewall_for_vm(vm)
 
             with self.subTest("removing netvm"):
                 vm.netvm = None
-                self.assertEqual(
-                    firewall(self.netvm1),
-                    {**dropped, base6: "", base6 + "/policy": "drop"},
-                )
+                self.assertEqual(firewall(self.netvm1), dropped_both)
                 vm.netvm = self.netvm1
 
             with self.subTest("detach fails, rules stay"):
@@ -392,10 +389,7 @@ class TC_00_NetVMMixin(
 
             with self.subTest("changing netvm"):
                 vm.netvm = self.netvm2
-                self.assertEqual(
-                    firewall(self.netvm1),
-                    {**dropped, base6: "", base6 + "/policy": "drop"},
-                )
+                self.assertEqual(firewall(self.netvm1), dropped_both)
                 self.assertEqual(firewall(self.netvm2), rules)
 
             with self.subTest("changing netvm while paused"):
@@ -412,11 +406,8 @@ class TC_00_NetVMMixin(
         vm.provides_network = True
         # as qubes.xml with a netvm loop loads
         vm._property_init(type(vm).netvm, vm)
-        with patch.object(
-            vm.features,
-            "check_with_netvm",
-            side_effect=AssertionError("followed the netvm loop"),
-        ):
+        loop = AssertionError("followed the netvm loop")
+        with patch.object(vm.features, "check_with_netvm", side_effect=loop):
             vm.on_domain_load_netvm_loop_check("domain-load")
         self.assertIsNone(vm.netvm)
 
@@ -501,8 +492,7 @@ class TC_00_NetVMMixin(
 
         vm = self.get_vm()
         self.setup_netvms(vm)
-        other = self.nonetvm
-        other.ip = vm.ip
+        self.nonetvm.ip = vm.ip
         qdb = self.netvm1._qdb_connection = qubes.tests.vm.qubesvm.TestQubesDB()
         base = "/qubes-firewall/{}".format(vm.ip)
         with patch.object(self.netvm1, "is_running", return_value=True):
@@ -511,16 +501,14 @@ class TC_00_NetVMMixin(
 
             with (
                 self.subTest("address of another running qube"),
-                patch.object(other, "is_running", return_value=True),
+                patch.object(self.nonetvm, "is_running", return_value=True),
             ):
                 vm.on_domain_shutdown_net("domain-shutdown")
                 self.assertEqual(qdb.data, rules)
 
             with (
                 self.subTest("netvm QubesDB fails"),
-                patch.object(
-                    qdb, "rm", side_effect=qubesdb.Error(104, "reset")
-                ),
+                patch.object(qdb, "rm", side_effect=qubesdb.Error),
                 self.assertLogs(vm.log, "WARNING"),
             ):
                 vm.on_domain_shutdown_net("domain-shutdown")
@@ -540,9 +528,7 @@ class TC_00_NetVMMixin(
 
             with (
                 self.subTest("netvm QubesDB not connected"),
-                patch(
-                    "qubesdb.QubesDB", side_effect=qubesdb.Error(111, "refused")
-                ),
+                patch("qubesdb.QubesDB", side_effect=qubesdb.Error),
             ):
                 self.netvm1._qdb_connection = None
                 vm.on_domain_shutdown_net("domain-shutdown")
diff --git a/qubes/vm/mix/net.py b/qubes/vm/mix/net.py
index 8dad4b0c..dce68aea 100644
--- a/qubes/vm/mix/net.py
+++ b/qubes/vm/mix/net.py
@@ -505,7 +505,8 @@ class NetVMMixin(qubes.events.Emitter):
         """Replace the firewall rules for *addresses* (IPv4, IPv6) of this VM
         in *netvm* with a drop-all rule set.
 
-        QubesDB errors are only logged: the netvm may be shutting down too.
+        QubesDB errors, and libvirt errors from is_running(), are only logged,
+        so the shutdown or netvm change goes on: the netvm may be stopping too.
         """
         import qubesdb  # pylint: disable=import-error
 
@@ -514,7 +515,7 @@ class NetVMMixin(qubes.events.Emitter):
         try:
             if netvm.untrusted_qdb is not None:
                 netvm.reload_firewall_for_vm(self, blocked_addresses=addresses)
-        except qubesdb.Error as e:
+        except (qubesdb.Error, libvirt.libvirtError) as e:
             self.log.warning("Cannot block traffic in netvm: %s", e)
 
     def reload_firewall_for_vm(self, vm, blocked_addresses=None):

### Scratch check of round 2 point 1 (uncommitted), source and output

import libvirt


class TC_99_ScratchWindow(TC_90_Qubes):
    """Scratch check for the plan round, never committed."""

    def _run(self, second_running):
        netvm1, netvm2 = [
            self.app.add_new_vm("AppVM", name=n, template=self.template, label="red")
            for n in ("netvm1", "netvm2")
        ]
        for n in (netvm1, netvm2):
            n.provides_network = True
            n.netvm = None
        self.app.default_netvm = netvm1
        lookups = []

        def netvm1_state():
            # libvirt doesn't know netvm1, so every lookup reaches libvirt;
            # the second one fails
            lookups.append(1)
            if len(lookups) > 1:
                raise libvirt.libvirtError("")
            return False

        running = {self.appvm_alt: True, self.appvm: second_running, netvm2: True}
        with (
            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda vm: running.get(vm, False)),
            mock.patch.object(netvm1, "is_running", side_effect=netvm1_state),
            mock.patch("qubes.vm.qubesvm.QubesVM.is_paused", lambda vm: vm is self.appvm_alt),
            mock.patch("qubes.vm.mix.net.NetVMMixin.detach_network"),
            mock.patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
        ):
            try:
                self.app.default_netvm = netvm2
                result = "completed"
            except libvirt.libvirtError:
                result = "refused (libvirtError)"
        print("SCRATCH second={} result={} lookups={} default={} paused-qube-deferred={!r}".format(
            "running" if second_running else "halted", result, len(lookups),
            self.app.default_netvm.name, self.appvm_alt.features.get("deferred-netvm-original")))
        self.appvm_alt.features.pop("deferred-netvm-original", None)
        self.app.default_netvm = None

    def test_1_paused_then_halted(self):
        self._run(False)

    def test_2_paused_then_running(self):
        self._run(True)

output on main fb2b66d8:
SCRATCH second=halted result=refused (libvirtError) lookups=2 default=netvm2 paused-qube-deferred='netvm1'
SCRATCH second=running result=refused (libvirtError) lookups=2 default=netvm2 paused-qube-deferred='netvm1'
output on this branch:
SCRATCH second=halted result=refused (libvirtError) lookups=2 default=netvm1 paused-qube-deferred='netvm1'
SCRATCH second=running result=refused (libvirtError) lookups=2 default=netvm1 paused-qube-deferred='netvm1'

Code excerpts, tree c99659fd (#1042 revision) on main fb2b66d8, QubesOS/qubes-core-admin.

### qubes/vm/mix/net.py (branch)
  310      @qubes.events.handler("domain-shutdown")
  311      def on_domain_shutdown_net(self, event, **kwargs):
  312          """Cleanup network interfaces of connected, running VMs.
  313  
  314          This will allow re-reconnecting them cleanly later.
  315          """
  316          # pylint: disable=unused-argument
  317          deferred_from = self.features.get("deferred-netvm-original", None)
  318          if deferred_from is not None:
  319              del self.features["deferred-netvm-original"]
  320          for vm in self.connected_vms:
  321              if not vm.is_running():
  322                  continue
  323              try:
  324                  vm.detach_network()
  325              except (qubes.exc.QubesException, libvirt.libvirtError):
  326                  # ignore errors
  327                  pass
  328          self.block_in_netvm(self.netvm, (self.ip, self.ip6))
  329  
  504      def block_in_netvm(self, netvm, addresses):
  505          """Replace the firewall rules for *addresses* (IPv4, IPv6) of this VM
  506          in *netvm* with a drop-all rule set.
  507  
  508          QubesDB errors are only logged: the netvm may be shutting down too.
  509          """
  510          import qubesdb  # pylint: disable=import-error
  511  
  512          if netvm is None:
  513              return
  514          try:
  515              if netvm.untrusted_qdb is not None:
  516                  netvm.reload_firewall_for_vm(self, blocked_addresses=addresses)
  517          except qubesdb.Error as e:
  518              self.log.warning("Cannot block traffic in netvm: %s", e)
  519  
  520      def reload_firewall_for_vm(self, vm, blocked_addresses=None):
  521          """Reload the firewall rules for the vm
  522  
  523          :param tuple blocked_addresses: the (IPv4, IPv6) addresses the vm had \
  524              when it stopped or left this netvm: write a drop-all rule set for \
  525              them instead of its rules
  526          """
  527          if not self.is_running():
  528              return
  529  
  530          if blocked_addresses is None:
  531              addresses, firewall = (vm.ip, vm.ip6), vm.firewall
  532          else:
  533              # an empty rule list drops everything
  534              addresses = blocked_addresses
  535              firewall = qubes.firewall.Firewall(vm, load=False)
  536          for addr_family, ip in zip((4, 6), addresses):
  537              if ip is None:
  538                  continue
  539              if blocked_addresses is not None and any(
  540                  other is not vm
  541                  and ip in (other.ip, other.ip6)
  542                  and other.is_running()
  543                  for other in self.connected_vms
  544              ):
  545                  # another running qube has this address, keep its rules
  546                  continue
  547              base_dir = "/qubes-firewall/{}/".format(ip)
  548              # remove old entries if any (but don't touch base empty entry - it
  549              # would trigger reload right away
  550              self.untrusted_qdb.rm(base_dir)
  551              # write new rules
  552              for key, value in firewall.qdb_entries(
  553                  addr_family=addr_family
  554              ).items():
  555                  self.untrusted_qdb.write(base_dir + key, value)
  556              # signal its done
  557              self.untrusted_qdb.write(base_dir[:-1], "")
  558  
  580      def reload_connected_ips(self):
  581          """
  582          Update list of IPs possibly connected to this machine.
  583          This is used by qubes-firewall to implement anti-spoofing.
  584          """
  585          connected_ips = [
  586              str(vm.visible_ip)
  587              for vm in self.connected_vms
  588              if vm.visible_ip is not None
  589          ]
  590          connected_ips6 = [
  591              str(vm.visible_ip6)
  592              for vm in self.connected_vms
  593              if vm.visible_ip6 is not None
  594          ]
  595  
  596          self.untrusted_qdb.write("/connected-ips", " ".join(connected_ips))
  597          self.untrusted_qdb.write("/connected-ips6", " ".join(connected_ips6))
  598  
  599      @qubes.events.handler("property-pre-reset:netvm")
  600      def on_property_pre_reset_netvm(self, event, name, oldvalue=None):
  601          """Sets the NetVM to default NetVM"""
  602          # pylint: disable=unused-argument
  603          # we are changing to default netvm
  604          newvalue = type(self).netvm.get_default(self)
  605          # check for netvm loop
  606          _setter_netvm(self, type(self).netvm, newvalue)
  607          if newvalue == oldvalue:
  608              return
  609          self.fire_event(
  610              "property-pre-set:netvm",
  611              pre_event=True,
  612              name="netvm",
  613              newvalue=newvalue,
  614              oldvalue=oldvalue,
  615          )
  616  
  617      @qubes.events.handler("property-reset:netvm")
  618      def on_property_reset_netvm(self, event, name, oldvalue=None):
  619          """Sets the NetVM to default NetVM"""
  620          # pylint: disable=unused-argument
  621          # we are changing to default netvm
  622          newvalue = self.netvm
  623          if newvalue == oldvalue:
  624              return
  625          self.fire_event(
  626              "property-set:netvm",
  627              name="netvm",
  628              newvalue=newvalue,
  629              oldvalue=oldvalue,
  630          )
  631  
  632      @qubes.events.handler("property-pre-set:netvm")
  633      def on_property_pre_set_netvm(self, event, name, newvalue, oldvalue=None):
  634          """Run sanity checks before setting a new NetVM"""
  635          # pylint: disable=unused-argument
  636          if newvalue is not None:
  637              if (
  638                  not self.app.vmm.offline_mode
  639                  and self.is_running()
  640                  and not newvalue.is_running()
  641              ):
  642                  raise qubes.exc.QubesVMNotStartedError(
  643                      newvalue,
  644                      "Cannot dynamically attach to stopped qube {!s}".format(
  645                          newvalue
  646                      ),
  647                  )
  648  
  649          # The default addresses depend on self.netvm, so save them before it
  650          # changes, and publish the drop-all rules on property-set:netvm only
  651          # if the change succeeds. A refused change leaves them here until the
  652          # next change replaces them. self.netvm is already the new netvm when
  653          # a deferred change is applied.
  654          self._netvm_left = None
  655          if (
  656              self.netvm is not None
  657              and newvalue != self.netvm
  658              and self.netvm.is_running()
  659          ):
  660              self._netvm_left = (self.netvm, (self.ip, self.ip6))
  661  
  662          deferred_from = self.features.get("deferred-netvm-original", None)
  663          if self.is_paused():
  664              if deferred_from is None:
  665                  self.features["deferred-netvm-original"] = getattr(
  666                      oldvalue, "name", ""
  667                  )
  668              return
  669  
  670          # don't check oldvalue, because it's missing if it was default
  671          if deferred_from is None:
  672              if self.netvm is None:
  673                  return
  674              if not (self.is_running() and self.netvm.is_running()):
  675                  return
  676  
  677          self.detach_network()
  678  
  679      @qubes.events.handler("property-set:netvm")
  680      def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
  681          """Replaces the current NetVM with a new one and fires
  682          net-domain-connect event
  683          """
  684          # pylint: disable=unused-argument
  685          left, self._netvm_left = self._netvm_left, None
  686          if left is not None:
  687              self.block_in_netvm(*left)
  688  
  689          if oldvalue is not None and oldvalue.is_running():
  690              oldvalue.reload_connected_ips()
  691  
  692          if newvalue is None:
  693              return
  694  
  695          if newvalue.is_running():
  696              newvalue.reload_connected_ips()
  697  
  698          if self.is_running():
  699              # refresh only network-related entries to avoid resetting
  700              # unrelated QubesDB entries such as keyboard layout
  701              self.update_qdb_netvm_entries()
  702              if not self.is_paused():
  703                  self.attach_network()
  704  
  705              newvalue.fire_event("net-domain-connect", vm=self)
  706  

### qubes/vm/qubesvm.py
 1172      @property
 1173      def libvirt_domain(self):
 1174          """Libvirt domain object from libvirt.
 1175  
 1176          May be :py:obj:`None`, if libvirt knows nothing about this domain.
 1177          """
 1178  
 1179          if self._libvirt_domain is not None:
 1180              return self._libvirt_domain
 1181  
 1182          if self.app.vmm.offline_mode:
 1183              return None
 1184  
 1185          try:
 1186              self._libvirt_domain = self.app.vmm.libvirt_conn.lookupByUUID(
 1187                  self.uuid.bytes
 1188              )
 1189          except libvirt.libvirtError as e:
 1190              if e.get_error_code() == libvirt.VIR_ERR_NO_DOMAIN:
 1191                  return None
 1192              raise
 1193          return self._libvirt_domain
 1194  
 1195      @property
 1196      def block_devices(self):
 1197          """Return all :py:class:`qubes.storage.BlockDevice` for current domain
 1198          for serialization in the libvirt XML template as <disk>.
 1199          """
 1200          return self.storage.block_devices()
 1201  
 1202      @property
 1203      def untrusted_qdb(self):
 1204          """QubesDB handle for this domain."""
 1205          if self._qdb_connection is None and self.is_running():
 1206              import qubesdb  # pylint: disable=import-error
 1207  
 1208              try:
 1209                  self._qdb_connection = qubesdb.QubesDB(self.name)
 1210              except qubesdb.Error:
 1211                  # Methods might try to access the qubesdb before it is ready.
 1212                  return None
 1213          return self._qdb_connection
 1921      def on_libvirt_domain_stopped(self, detail):
 1922          """Handle VIR_DOMAIN_EVENT_STOPPED events from libvirt.
 1923  
 1924          This is not a Qubes event handler. Instead we do some sanity checks
 1925          and synchronization with start() and then emits Qubes events.
 1926          """
 1927          self._is_running = False
 1928          self._power_state = "Halted"
 1929          self._start_time = None
 1930  
 2128          self._power_state = "Halting"
 2129          try:
 2130              async with self.change_libvirt_state(event="STOPPED"):
 2131                  self.libvirt_domain.destroy()
 2132          except libvirt.libvirtError as e:
 2133              if e.get_error_code() == libvirt.VIR_ERR_OPERATION_INVALID:
 2134                  self._is_running = False
 2135                  self._power_state = "Halted"
 2136                  raise qubes.exc.QubesVMNotStartedError(self)
 2137              self._is_running = None
 2138              self._power_state = None
 2139              raise
 2805      def libvirt_undefine(self):
 2806          """Undefine domain object in libvirt"""
 2807          try:
 2808              if self.libvirt_domain:
 2809                  self.libvirt_domain.undefine()
 2810          except libvirt.libvirtError as e:
 2811              if e.get_error_code() == libvirt.VIR_ERR_NO_DOMAIN:
 2812                  # already undefined
 2813                  pass
 2814          if self._libvirt_domain is not None:
 2815              self._libvirt_domain.close()
 2816              self._libvirt_domain = None
 3065      def is_running(self):
 3066          """Check whether this domain is active. This is not the same as
 3067          ``Running`` power state, it only means the qube has a libvirt ID.
 3068  
 3069          :returns: :py:obj:`True` if this domain is started, \
 3070              :py:obj:`False` otherwise.
 3071          :rtype: bool
 3072          """
 3073  
 3074          if self.app.vmm.offline_mode:
 3075              return False
 3076  
 3077          if self.libvirt_domain is None:
 3078              self._is_running = False
 3079              return self._is_running
 3080  
 3081          if self._is_running is None:
 3082              self._is_running = bool(self.libvirt_domain.isActive())
 3083          return self._is_running

### qubes/app.py
   89      def __getattr__(self, attrname):
   90          attr = getattr(self._vm, attrname)
   91          if not isinstance(attr, collections.abc.Callable):
   92              return attr
   93  
   94          @functools.wraps(attr)
   95          def wrapper(*args, **kwargs):
   96              try:
   97                  return getattr(self._vm, attrname)(*args, **kwargs)
   98              except libvirt.libvirtError:
   99                  if self._reconnect_if_dead():
  100                      return getattr(self._vm, attrname)(*args, **kwargs)
  101                  raise
  102  
  103          del wrapper.__wrapped__
  104          del attr
  105          return wrapper
 1942          if old_connection:
 1943              # If this is libvirt restart, check if ensure no shutdown events
 1944              # were missed. on_libvirt_domain_stopped() can deal with duplicated
 1945              # events.
 1946              for vm in self.domains.values():
 1947                  if not vm.is_running():
 1948                      vm.on_libvirt_domain_stopped(
 1949                          detail=libvirt.VIR_DOMAIN_EVENT_STOPPED_SHUTDOWN
 1950                      )
 2037      @qubes.events.handler(
 2038          "property-pre-set:default_netvm", "property-pre-reset:default_netvm"
 2039      )
 2040      def on_property_pre_set_default_netvm(
 2041          self, event, name, newvalue=None, oldvalue=None
 2042      ):
 2043          # pylint: disable=unused-argument,invalid-name
 2044          # on reset, newvalue is not given: the default is None
 2045          for vm in self.domains:
 2046              if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
 2047                  # Use pre-set event instead of pre-reset, so it can get both
 2048                  # old and new values, and perform necessary actions.
 2049                  # Especially, it needs to detach old netvm.
 2050                  vm.fire_event(
 2051                      "property-pre-set:netvm",
 2052                      pre_event=True,
 2053                      name="netvm",
 2054                      newvalue=newvalue,
 2055                      oldvalue=oldvalue,
 2056                  )
 2057  
 2058      @qubes.events.handler(
 2059          "property-set:default_netvm", "property-reset:default_netvm"
 2060      )
 2061      def on_property_set_default_netvm(
 2062          self, event, name, newvalue=None, oldvalue=None
 2063      ):
 2064          # pylint: disable=unused-argument
 2065          for vm in self.domains:
 2066              if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
 2067                  # fire property-reset:netvm as it is responsible for resetting
 2068                  # netvm to its default value
 2069                  vm.fire_event(
 2070                      "property-reset:netvm", name="netvm", oldvalue=oldvalue
 2071                  )

### #1044's new first commit (queued, tree 6ffe600d), qubes/app.py on_property_set_default_netvm()
+                try:
+                    vm.fire_event(
+                        "property-reset:netvm", name="netvm", oldvalue=oldvalue
+                    )
+                except (qubes.exc.QubesException, libvirt.libvirtError):
+                    vm.log.warning("Cannot update network", exc_info=1)

### qubes-core-qubesdb python/qubesdb.c (ec6e8299)
  442  static PyObject *none(bool result)
  443  {
  444      if (result) {
  445          Py_INCREF(Py_None);
  446          return Py_None;
  447      }
  448      else {
  449          if (errno == EPIPE) {
  450              PyErr_SetString(qdb_disconnected_error, "QubesDB disconnected");
  451          } else if (errno == EINTR) {
  452              PyErr_SetFromErrno(PyExc_OSError);
  453          } else {
  454              PyErr_SetFromErrno(qdb_error);
  455          }
  456          return NULL;
  457      }
  458  }
  580      qdb_error = PyErr_NewException(PKG ".Error", PyExc_RuntimeError, NULL);
  581  
  582      Py_INCREF(&qdbhandle_type);
  583      PyModule_AddObject(m, CLS, (PyObject *)&qdbhandle_type);
  584  
  585      Py_INCREF(qdb_error);
  586      PyModule_AddObject(m, "Error", qdb_error);
  587  
  588      qdb_disconnected_error = PyErr_NewExceptionWithDoc(
  589              PKG ".DisconnectedError",
  590              "Raised when connection to QubesDB daemon was broken",
  591              qdb_error,
  592              NULL
  593              );
  594      Py_INCREF(qdb_disconnected_error);
  595      PyModule_AddObject(m, "DisconnectedError", qdb_disconnected_error);

### qubes-core-agent-linux qubesagent/firewall.py (573c5c05)
  115      def read_rules(self, target):
  116          """Read rules from QubesDB and return them as a list of dicts"""
  117          entries = self.qdb.multiread('/qubes-firewall/{}/'.format(target))
  118          assert isinstance(entries, dict)
  119          # drop full path
  120          entries = dict(((k.split('/')[3], v.decode())
  121                          for k, v in entries.items()))
  122          if 'policy' not in entries:
  123              raise RuleParseError('No \'policy\' defined')
  124          policy = entries.pop('policy')
  309      def handle_addr(self, addr):
  310          try:
  311              rules = self.read_rules(addr)
  312              self.apply_rules(addr, rules)
  313          except RuleParseError as e:
  314              self.log_error(
  315                  'Failed to parse rules for {} ({}), blocking traffic'.format(
  316                      addr, str(e)
  317                  ))
  318              self.apply_rules(addr, [{'action': 'drop'}])
  319          except RuleApplyError as e:
  320              self.log_error(
  321                  'Failed to apply rules for {} ({}), blocking traffic'.format(
  322                      addr, str(e))
  323              )
  324              # retry with fallback rules
  325              try:
  326                  self.apply_rules(addr, [{'action': 'drop'}])