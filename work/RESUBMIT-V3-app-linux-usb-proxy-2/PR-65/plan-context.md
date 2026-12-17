# ben-grande's review of QubesOS/qubes-app-linux-usb-proxy#65, 17 Dec 2026 (verbatim)

Review 6388377284 body (09:30 UTC): "I have reviewed the commits. It is fine to squash the first and second commits together, so if something happens, Marek has to revert a single commit."

r4959885534 on qubesusbproxy/core3ext.py line 717 (commit 1408a04, attach handler, the except CalledProcessError branch): "Invalidate the cache in any exception that happens. `QubesVM.run_service` can raise `QubesVMNotRunningError` if domain is paused."

r4959889468 on line 756 (detach handler): link to r4959885534 (same comment).

r4959935515 on line 698 (the "update the cache before the call, to avoid sending duplicated events" lines): "I don't like that the cache changed before the attach/detach is really made. Can you avoid the duplicated events?"

Earlier: ben's review 6376499969 (16 Dec) said it is fine to continue on #65; marmarek (16 Dec) offered #65 as the fix if ben wants to restore the cache.
diff --git a/qubesusbproxy/core3ext.py b/qubesusbproxy/core3ext.py
index 8d07a48..71bfc1c 100644
--- a/qubesusbproxy/core3ext.py
+++ b/qubesusbproxy/core3ext.py
@@ -523,6 +523,8 @@ class USBDeviceExtension(qubes.ext.Extension):
             "/etc/qubes-rpc/qubes.USB"
         )
         self.devices_cache = collections.defaultdict(dict)
+        # (backend name, port id) being attached or detached right now
+        self.ports_in_progress = set()
         self.autoattach_locks = collections.defaultdict(asyncio.Lock)
 
     async def _auto_attach_devices(self, vm):
@@ -606,6 +608,13 @@ class USBDeviceExtension(qubes.ext.Extension):
             (dev.port_id, dev.attachment)
             for dev in self.on_device_list_usb(vm, None)
         )
+        # a port being attached or detached keeps its cached value, to avoid
+        # duplicated events: the handler updates the cache when the call
+        # succeeds, and its caller sends the event
+        cache = self.devices_cache[vm.name]
+        for backend_name, port_id in self.ports_in_progress:
+            if backend_name == vm.name and port_id in current_devices:
+                current_devices[port_id] = cache.get(port_id)
         utils.device_list_change(self, current_devices, vm, path, USBDevice)
 
     @qubes.ext.handler("device-list:usb")
@@ -695,14 +704,11 @@ class USBDeviceExtension(qubes.ext.Extension):
         if stubdom_qrexec:
             extra_kwargs["stubdom"] = True
 
-        # update the cache before the call, to avoid sending duplicated events
-        # (one on qubesdb watch and the other by the caller of this method)
-        backend_ports = self.devices_cache[device.backend_domain.name]
-        backend_ports[device.port_id] = vm
-
+        in_progress = (device.backend_domain.name, device.port_id)
         with allow_usb_service(
             device.port_id, name, device.backend_domain.name
         ):
+            self.ports_in_progress.add(in_progress)
             try:
                 await vm.run_service_for_stdio(
                     "qubes.USBAttach",
@@ -713,8 +719,6 @@ class USBDeviceExtension(qubes.ext.Extension):
                 )
             except subprocess.CalledProcessError as e:
                 # pylint: disable=raise-missing-from
-                # not attached, revert the cache update above
-                backend_ports[device.port_id] = None
                 if e.returncode == 127:
                     raise USBProxyNotInstalled(
                         "qubes-usb-proxy not installed in the VM"
@@ -723,6 +727,9 @@ class USBDeviceExtension(qubes.ext.Extension):
                     f"Device attach failed: {sanitize_stderr_for_log(e.output)}"
                     f" {sanitize_stderr_for_log(e.stderr)}"
                 )
+            finally:
+                self.ports_in_progress.discard(in_progress)
+        self.devices_cache[device.backend_domain.name][device.port_id] = vm
 
     @qubes.ext.handler("device-pre-detach:usb")
     async def on_device_detach_usb(self, vm, event, port):
@@ -738,12 +745,9 @@ class USBDeviceExtension(qubes.ext.Extension):
                 f"Device {port} not connected to VM {vm.name}"
             )
 
-        # update the cache before the call, to avoid sending duplicated events
-        # (one on qubesdb watch and the other by the caller of this method)
         backend = attached.backend_domain
-        backend_ports = self.devices_cache[backend.name]
-        backend_ports[attached.port_id] = None
-
+        in_progress = (backend.name, attached.port_id)
+        self.ports_in_progress.add(in_progress)
         try:
             await backend.run_service_for_stdio(
                 "qubes.USBDetach",
@@ -752,12 +756,13 @@ class USBDeviceExtension(qubes.ext.Extension):
             )
         except subprocess.CalledProcessError as e:
             # pylint: disable=raise-missing-from
-            # still attached, revert the cache update above
-            backend_ports[attached.port_id] = vm
             raise QubesUSBException(
                 f"Device detach failed: {sanitize_stderr_for_log(e.output)}"
                 f" {sanitize_stderr_for_log(e.stderr)}"
             )
+        finally:
+            self.ports_in_progress.discard(in_progress)
+        self.devices_cache[backend.name][attached.port_id] = None
 
     @qubes.ext.handler("device-pre-assign:usb")
     async def on_device_assign_usb(self, vm, event, device, options):
diff --git a/qubesusbproxy/tests.py b/qubesusbproxy/tests.py
index 9205da2..07318dc 100644
--- a/qubesusbproxy/tests.py
+++ b/qubesusbproxy/tests.py
@@ -1056,44 +1056,94 @@ class TC_30_USBProxy_core3(qubes.tests.QubesTestCase):
         back, front = self.added_assign_setup()
         front.qid = 2
         front.virt_mode = "pvh"
-        front.run_service_for_stdio = AsyncMock(
-            side_effect=subprocess.CalledProcessError(127, "qubes.USBAttach")
-        )
         dev = qubesusbproxy.core3ext.USBDevice(Port(back, "1-1", "usb"))
 
         loop = asyncio.get_event_loop()
-        with mock.patch("qubesusbproxy.core3ext.allow_usb_service"):
-            with self.assertRaises(qubesusbproxy.core3ext.USBProxyNotInstalled):
-                loop.run_until_complete(
-                    self.ext.on_device_attach_usb(
-                        front, "device-pre-attach:usb", dev, {}
-                    )
-                )
-
-        attached = self.ext.on_device_list_attached(front, None)
-        self.assertEqual(list(attached), [])
+        for error in (
+            subprocess.CalledProcessError(127, "qubes.USBAttach"),
+            qubes.exc.QubesVMNotRunningError(front, "paused"),
+        ):
+            with self.subTest(error=error):
+                front.run_service_for_stdio = AsyncMock(side_effect=error)
+                with mock.patch("qubesusbproxy.core3ext.allow_usb_service"):
+                    with self.assertRaises(qubes.exc.QubesException):
+                        loop.run_until_complete(
+                            self.ext.on_device_attach_usb(
+                                front, "device-pre-attach:usb", dev, {}
+                            )
+                        )
+
+                attached = self.ext.on_device_list_attached(front, None)
+                self.assertEqual(list(attached), [])
 
     def test_033_failed_detach_still_listed(self):
         back, front = self.added_assign_setup(attachment="front-vm")
         front.qid = 2
-        back.run_service_for_stdio = AsyncMock(
-            side_effect=subprocess.CalledProcessError(
-                1, "qubes.USBDetach", output=b"", stderr=b""
-            )
-        )
         self.ext.devices_cache = {"sys-usb": {"1-1": front}, "front-vm": {}}
         port = Port(back, "1-1", "usb")
 
         loop = asyncio.get_event_loop()
-        with self.assertRaises(qubesusbproxy.core3ext.QubesUSBException):
-            loop.run_until_complete(
-                self.ext.on_device_detach_usb(
-                    front, "device-pre-detach:usb", port
+        for error in (
+            subprocess.CalledProcessError(
+                1, "qubes.USBDetach", output=b"", stderr=b""
+            ),
+            qubes.exc.QubesVMNotRunningError(back, "paused"),
+        ):
+            with self.subTest(error=error):
+                back.run_service_for_stdio = AsyncMock(side_effect=error)
+                with self.assertRaises(qubes.exc.QubesException):
+                    loop.run_until_complete(
+                        self.ext.on_device_detach_usb(
+                            front, "device-pre-detach:usb", port
+                        )
+                    )
+
+                attached = self.ext.on_device_list_attached(front, None)
+                self.assertEqual([dev.port for dev, _ in attached], [port])
+
+    @unittest.mock.patch(
+        "qubes.ext.utils.resolve_conflicts_and_attach", new_callable=Mock
+    )
+    def test_034_qubesdb_change_during_call(self, _resolver):
+        # the backend writes the attachment to QubesDB during the call;
+        # only the caller of attach and detach sends the event
+        back, front = self.added_assign_setup()
+        front.qid = 2
+        front.virt_mode = "pvh"
+        self.ext.devices_cache = {"sys-usb": {"1-1": None}, "front-vm": {}}
+        dev = qubesusbproxy.core3ext.USBDevice(Port(back, "1-1", "usb"))
+        path = "/qubes-usb-devices/1-1/connected-to"
+        cached = []
+
+        def service(connected_to):
+            async def call(*_args, **_kwargs):
+                back.untrusted_qdb._data[path] = connected_to
+                self.ext.on_qdb_change(back, None, path)
+                cached.append(self.ext.devices_cache["sys-usb"]["1-1"])
+
+            return AsyncMock(side_effect=call)
+
+        front.run_service_for_stdio = service(b"front-vm")
+        back.run_service_for_stdio = service(b"")
+
+        loop = asyncio.get_event_loop()
+        with mock.patch("qubesusbproxy.core3ext.allow_usb_service"):
+            with mock.patch("asyncio.ensure_future"):
+                loop.run_until_complete(
+                    self.ext.on_device_attach_usb(
+                        front, "device-pre-attach:usb", dev, {}
+                    )
                 )
-            )
+                cached.append(self.ext.devices_cache["sys-usb"]["1-1"])
+                loop.run_until_complete(
+                    self.ext.on_device_detach_usb(
+                        front, "device-pre-detach:usb", dev.port
+                    )
+                )
+                cached.append(self.ext.devices_cache["sys-usb"]["1-1"])
 
-        attached = self.ext.on_device_list_attached(front, None)
-        self.assertEqual([dev.port for dev, _ in attached], [port])
+        front.fire_event_async.assert_not_called()
+        self.assertEqual(cached, [None, front, front, None])
 
     @staticmethod
     def usb_device_with_desc(desc, interfaces=b":030000:"):
