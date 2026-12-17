# Evidence for PLAN-set-move.md

## Moved variant (fix part)
```diff
diff --git a/qubes/vm/mix/net.py b/qubes/vm/mix/net.py
index 8fabb070..47342b49 100644
--- a/qubes/vm/mix/net.py
+++ b/qubes/vm/mix/net.py
@@ -324,6 +324,7 @@ class NetVMMixin(qubes.events.Emitter):
             except (qubes.exc.QubesException, libvirt.libvirtError):
                 # ignore errors
                 pass
+        self.block_in_netvm(self.netvm)
 
     @qubes.events.handler("domain-start")
     async def on_domain_started_net(self, event, **kwargs):
@@ -499,8 +500,28 @@ class NetVMMixin(qubes.events.Emitter):
 
         return self.netvm is not None
 
-    def reload_firewall_for_vm(self, vm):
-        """Reload the firewall rules for the vm"""
+    def block_in_netvm(self, netvm):
+        """Replace the firewall rules of this VM in *netvm* with a drop-all
+        rule set.
+
+        QubesDB errors are only logged: the netvm may be shutting down too.
+        """
+        import qubesdb  # pylint: disable=import-error
+
+        if netvm is None:
+            return
+        try:
+            if netvm.untrusted_qdb is not None:
+                netvm.reload_firewall_for_vm(self, attached=False)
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
 
@@ -508,14 +529,24 @@ class NetVMMixin(qubes.events.Emitter):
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
@@ -633,6 +664,9 @@ class NetVMMixin(qubes.events.Emitter):
         net-domain-connect event
         """
         # pylint: disable=unused-argument
+        if oldvalue != newvalue and self.is_running():
+            self.block_in_netvm(oldvalue)
+
         if oldvalue is not None and oldvalue.is_running():
             oldvalue.reload_connected_ips()
 
```
## Scratch sub-test added for the netvm=None check
```diff
diff --git a/qubes/tests/vm/mix/net.py b/qubes/tests/vm/mix/net.py
index ebb9c1d8..c2f41955 100644
--- a/qubes/tests/vm/mix/net.py
+++ b/qubes/tests/vm/mix/net.py
@@ -372,6 +372,13 @@ class TC_00_NetVMMixin(
                 self.assertEqual(firewall(self.netvm1), published)
                 del vm.features["deferred-netvm-original"]
 
+            with self.subTest("SCRATCH netvm set to none"):
+                vm.netvm = None
+                self.assertEqual(firewall(self.netvm1), {**dropped, base6: "", base6 + "/policy": "drop"})
+                vm.netvm = self.netvm1
+                self.netvm1.reload_firewall_for_vm(vm)
+                self.assertEqual(firewall(self.netvm1)[base + "/0000"], "action=accept")
+
             with self.subTest("detach fails, rules stay"):
                 mock_detach.side_effect = qubes.exc.QubesVMError(vm, "test")
                 with self.assertRaises(qubes.exc.QubesVMError):
```
## run-tests output, arm2-final
```text
commit 6952c9cc210a5b4a1bd2e05cfa7ba12f0797fa79 tree 1e2b322b2904a6e722a0e0a5c58b24a632adc3d3
host qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 2026-12-17T20:15:36Z
image 904d86787df79f38c12eae716315e3e2dd14dc440ee5d3b8473a0b545065d751
losetup: /tmp/tmp.mxTqW4F0e6: failed to set up loop device: No such file or directory
E               AssertionError: {'/qu[42 chars]wall/fd09:24ef:4179::a89:1/policy': 'drop', '/[145 chars]rop'} != {'/qu[42 chars]wall/10.137.0.1/policy': 'drop', '/qubes-firew[82 chars]rop'}
E                 {'/qubes-firewall/10.137.0.1': '',
E                  '/qubes-firewall/10.137.0.1/policy': 'drop',
E                  '/qubes-firewall/fd09:24ef:4179::a89:1': '',
E               -  '/qubes-firewall/fd09:24ef:4179::a89:1/0000': 'action=accept',
E                  '/qubes-firewall/fd09:24ef:4179::a89:1/policy': 'drop'}
============== 1 failed, 14 passed, 1 skipped, 1 warning in 1.74s ==============
```
## run-tests output, set-variant-none
```text
commit ddb3a8ae6b04baa9de61859e5e02f01139bf6662 tree 7db988c71a4e25ec596c5496b74165dcb7e899a8
host qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 2026-12-17T20:17:32Z
image 904d86787df79f38c12eae716315e3e2dd14dc440ee5d3b8473a0b545065d751
losetup: /tmp/tmp.myB2Rr2VKe: failed to set up loop device: No such file or directory
E               AssertionError: {'/qu[18 chars]7.0.1/policy': 'drop', '/qubes-firewall/10.137[221 chars]: ''} != {'/qu[18 chars]7.0.1': '', '/qubes-firewall/10.137.0.1/policy[106 chars]rop'}
E                 {'/qubes-firewall/10.137.0.1': '',
E               -  '/qubes-firewall/10.137.0.1/0000': 'action=accept',
E                  '/qubes-firewall/10.137.0.1/policy': 'drop',
E                  '/qubes-firewall/fd09:24ef:4179::a89:1': '',
E               -  '/qubes-firewall/fd09:24ef:4179::a89:1/0000': 'action=accept',
E                  '/qubes-firewall/fd09:24ef:4179::a89:1/policy': 'drop'}
================= 1 failed, 15 deselected, 1 warning in 0.41s ==================
```
## run-tests output, pr-head-none
```text
commit 61122a255b7c9866a5a05b2aca5dfb251129eacd tree fd6d00bcbded39151ad7cb46e3eb151f0f89d15c
host qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636 2026-12-17T20:17:36Z
image 904d86787df79f38c12eae716315e3e2dd14dc440ee5d3b8473a0b545065d751
losetup: /tmp/tmp.La9HKv4r00: failed to set up loop device: No such file or directory
================= 1 passed, 15 deselected, 1 warning in 0.27s ==================
```
## main fb2b66d8 qubes/vm/mix/net.py 49-66
```python
def _default_ip(self):
    if not self.is_networked():
        return None
    if self.netvm is not None:
        return self.netvm.get_ip_for_vm(self)  # pylint: disable=no-member

    return self.get_ip_for_vm(self)


def _default_ip6(self):
    if not self.is_networked():
        return None
    if not self.features.check_with_netvm("ipv6", False):
        return None
    if self.netvm is not None:
        return self.netvm.get_ip6_for_vm(self)  # pylint: disable=no-member

    return self.get_ip6_for_vm(self)
```
