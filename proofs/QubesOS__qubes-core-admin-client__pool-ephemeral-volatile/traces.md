<details><summary>Before: stock python3-qubesadmin-4.3.36-1 (bare metal, KSM off)</summary>

```text
host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:25:32Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
##### EXP-U2-05: qubesadmin Pool.ephemeral_volatile
$ qvm-pool add e2e-u2v-pool file -o dir_path=/var/lib/qubes/e2e-u2v-pool -o ephemeral_volatile=True
[exit 0]
$ qvm-pool info vm-pool | grep ephemeral; qvm-pool info e2e-u2v-pool | grep ephemeral
ephemeral_volatile  False
ephemeral_volatile  True
$ python3 /root/e2e/exp-u2-ver/e2e/t05.py
vm-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=True
varlibqubes: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=True
e2e-u2v-pool: config['ephemeral_volatile']='True'  Pool.ephemeral_volatile=True
[exit 0]
$ qvm-pool set e2e-u2v-pool -o ephemeral_volatile=False
[exit 0]
$ python3 /root/e2e/exp-u2-ver/e2e/t05.py
vm-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=True
varlibqubes: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=True
e2e-u2v-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=True
[exit 0]
$ qvm-pool remove e2e-u2v-pool
[exit 0]
$ qvm-pool list
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
[exit 0]
```

</details>

<details><summary>After: patched python3-qubesadmin-4.3.36-1.u2vcli (bare metal, KSM off)</summary>

```text
host=bare-metal host 2 boot_id=ef0697c8-6fe4-404b-a5cb-a2e10a927de9 date=2026-12-12T16:32:47Z xen=4.19.6 dom0_kernel=6.18.66-2.qubes.fc41.x86_64 dom0_KSM_run=0
qubes-core-dom0-4.3.53-1.u2vcore.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.u2vusb.fc41.noarch
python3-qubesadmin-4.3.36-1.u2vcli.fc41.noarch
qubes-core-admin-client-4.3.36-1.u2vcli.fc41.noarch
##### EXP-U2-05: qubesadmin Pool.ephemeral_volatile
$ qvm-pool add e2e-u2v-pool file -o dir_path=/var/lib/qubes/e2e-u2v-pool -o ephemeral_volatile=True
[exit 0]
$ qvm-pool info vm-pool | grep ephemeral; qvm-pool info e2e-u2v-pool | grep ephemeral
ephemeral_volatile  False
ephemeral_volatile  True
$ python3 /root/e2e/exp-u2-ver/e2e/t05.py
vm-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=False
varlibqubes: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=False
e2e-u2v-pool: config['ephemeral_volatile']='True'  Pool.ephemeral_volatile=True
[exit 0]
$ qvm-pool set e2e-u2v-pool -o ephemeral_volatile=False
[exit 0]
$ python3 /root/e2e/exp-u2-ver/e2e/t05.py
vm-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=False
varlibqubes: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=False
e2e-u2v-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=False
[exit 0]
$ qvm-pool remove e2e-u2v-pool
[exit 0]
$ qvm-pool list
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
[exit 0]
```

</details>

<details><summary>Unit: qubesadmin.tests.storage before/after</summary>

```text
diff --git a/qubesadmin/storage.py b/qubesadmin/storage.py
index 11f2d4f..11dabb7 100644
--- a/qubesadmin/storage.py
+++ b/qubesadmin/storage.py
@@ -448,7 +448,7 @@ class Pool:
     def ephemeral_volatile(self) -> bool:
         """Whether volatile volumes in this pool should be encrypted with an
            ephemeral key in dom0"""
-        return bool(self.config['ephemeral_volatile'])
+        return self.config['ephemeral_volatile'] == 'True'
 
     @ephemeral_volatile.setter
     def ephemeral_volatile(self, value: object) -> None:
diff --git a/qubesadmin/tests/storage.py b/qubesadmin/tests/storage.py
index 96e73cd..eb7f5c3 100644
--- a/qubesadmin/tests/storage.py
+++ b/qubesadmin/tests/storage.py
@@ -263,6 +263,19 @@ class TestPool(qubesadmin.tests.QubesTestCase):
         self.assertEqual(pool.usage, 102400)
         self.assertAllCalled()
 
+    def test_013_ephemeral_volatile(self):
+        self.app.expected_calls[('dom0', 'admin.pool.List', None, None)] = \
+            b'0\x00file\nlvm\n'
+        self.app.expected_calls[('dom0', 'admin.pool.Info', 'file', None)] = \
+            b'0\x00driver=file\n' \
+            b'ephemeral_volatile=False\n'
+        self.app.expected_calls[('dom0', 'admin.pool.Info', 'lvm', None)] = \
+            b'0\x00driver=lvm_thin\n' \
+            b'ephemeral_volatile=True\n'
+        self.assertIs(self.app.pools['file'].ephemeral_volatile, False)
+        self.assertIs(self.app.pools['lvm'].ephemeral_volatile, True)
+        self.assertAllCalled()
+
     def test_020_volumes(self):
         self.app.expected_calls[('dom0', 'admin.pool.List', None, None)] = \
             b'0\x00file\nlvm\n'
--- after (patched main):
----------------------------------------------------------------------
Ran 30 tests in 0.012s

OK
--- before (new test on unpatched main storage.py):
FAIL: test_013_ephemeral_volatile (qubesadmin.tests.storage.TestPool.test_013_ephemeral_volatile)
AssertionError: True is not False
Ran 30 tests in 0.004s
FAILED (failures=1)
```

</details>
