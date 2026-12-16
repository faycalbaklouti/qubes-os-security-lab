import asyncio, unittest
from unittest import mock
from qubesusbproxy.tests import TC_30_USBProxy_core3 as Base

class Delete(Base):
    def _shutdown_then_delete(self, gone):
        back, front = self.added_assign_setup(attachment="front-vm")
        self.ext.devices_cache = {"sys-usb": {"1-1": front}, "front-vm": {}}
        target = back if gone == "backend" else front
        with mock.patch("asyncio.ensure_future"), mock.patch("qubes.ext.utils.resolve_conflicts_and_attach", new_callable=mock.Mock):
            asyncio.get_event_loop().run_until_complete(self.ext.on_domain_shutdown(target, None))
        del back.app.domains[target.name]
        return back, front

    def test_backend_shutdown_then_delete(self):
        back, front = self._shutdown_then_delete("backend")
        print("\nbackend gone: cache", dict(self.ext.devices_cache), "listed for front:", list(self.ext.on_device_list_attached(front, None)))
        self.assertEqual(self.ext.devices_cache["sys-usb"], {})
        self.assertEqual(list(self.ext.on_device_list_attached(front, None)), [])

    def test_frontend_shutdown_then_delete(self):
        back, front = self._shutdown_then_delete("frontend")
        print("\nfrontend gone: cache", dict(self.ext.devices_cache))
        self.assertIsNone(self.ext.devices_cache["sys-usb"]["1-1"])

del Base
