import asyncio
import inspect
import logging
import sys
import time
import types
import unittest.mock as mock

import libvirt

try:
    import xen.lowlevel
except ImportError:
    xen = types.ModuleType("xen")
    xen.lowlevel = types.ModuleType("xen.lowlevel")
    xen.lowlevel.xc = mock.Mock()
    xen.lowlevel.xs = mock.Mock()
    sys.modules["xen"] = xen
    sys.modules["xen.lowlevel"] = xen.lowlevel

import qubes.app
import qubes.qmemman.systemstate as ss
from qubes.qmemman.domainstate import DomainState
import qubes.tests
import qubes.tests.integ.misc as misc
import qubes.tests.vm.qubesvm as tq

REBOOT = 8


class TC_Verify_Lead1(tq.QubesVMTestsMixin, qubes.tests.QubesTestCase):
    def _vm(self):
        vm = self.get_vm()
        self.fired = []

        async def fire(event, **kwargs):
            self.fired.append(event)

        vm.fire_event_async = fire
        self.dom = mock.Mock()
        vm._libvirt_domain = self.dom
        vm.get_power_state = mock.Mock(return_value="Halted")
        vm.cancel_start = mock.AsyncMock(return_value=False)
        vm.save_mem = mock.AsyncMock()
        vm.start = mock.AsyncMock()
        self.waiter = []
        vm.end_lifecycle_waiter = lambda event, exc=None: self.waiter.append((event, repr(exc)))
        vm._domain_stopped_event_received = False
        vm._domain_stopped_event_handled = False
        vm._id = 42
        return vm

    def _run_stop(self, vm, detail):
        async def go():
            vm.on_libvirt_domain_stopped(detail=detail)
            tasks = [t for t in asyncio.all_tasks() if t is not asyncio.current_task()]
            res = await asyncio.gather(*tasks, return_exceptions=True)
            await asyncio.sleep(0)
            return res

        return self.loop.run_until_complete(go())

    def test_01_reboot_default_off_destroys_and_fires_events(self):
        vm = self._vm()
        with mock.patch.object(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT", REBOOT, create=True):
            res = self._run_stop(vm, REBOOT)
        errs = [r for r in res if isinstance(r, BaseException)]
        self.assertEqual(errs, [], f"unexpected exception: {errs!r}")
        self.assertEqual(self.dom.destroy.call_count, 1)
        self.assertEqual(self.fired, ["domain-stopped", "domain-shutdown"])
        self.assertEqual(vm._id, -1)
        self.assertEqual(vm.start.call_count, 0)

    def test_02_reboot_allowed_once_restarts_once_then_stops(self):
        vm = self._vm()
        vm.allowed_reboots = 1
        with mock.patch.object(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT", REBOOT, create=True):
            res1 = self._run_stop(vm, REBOOT)
            self.assertEqual([r for r in res1 if isinstance(r, BaseException)], [])
            self.assertEqual(vm.start.call_count, 1)
            self.assertEqual(vm.save_mem.await_count, 1)
            self.assertEqual(self.dom.destroy.call_count, 1)
            self.assertEqual(vm.allowed_reboots_counter, 1)

            vm._domain_stopped_event_received = False
            vm._domain_stopped_event_handled = False
            vm._id = 43
            self.fired.clear()
            res2 = self._run_stop(vm, REBOOT)
            self.assertEqual([r for r in res2 if isinstance(r, BaseException)], [])
            self.assertEqual(vm.start.call_count, 1)
            self.assertEqual(self.dom.destroy.call_count, 2)
            self.assertEqual(vm.allowed_reboots_counter, 0)

    def test_03_qmemman_save_mem_and_release_unclaimed(self):
        class FakeXC:
            def domain_getinfo(self, domid, count):
                return [{"domid": domid, "maxmem_kb": 1024 * 1024}]

        st = ss.SystemState()
        st.xc = FakeXC()
        st.dom_dict["12"] = DomainState("12")
        ok = st.save_mem("12")
        self.assertTrue(ok)
        self.assertGreater(st.dom_dict["12"].reserved, 0.0)
        self.assertEqual(st.dom_dict["12"].mem_max, 1024 * 1024 * 1024)

        st.dom_dict["12"].reserved = time.monotonic() - ss.UNCLAIMED_EXPIRATION_S - 1.0
        errors = []

        class StrictHandler(logging.Handler):
            def emit(self, record):
                try:
                    self.format(record)
                except Exception as exc:
                    errors.append(exc)

        h = StrictHandler()
        st.log.setLevel(logging.DEBUG)
        st.log.addHandler(h)
        try:
            st.release_unclaimed_mem()
        finally:
            st.log.removeHandler(h)
        self.assertNotIn("12", st.dom_dict)
        self.assertEqual(errors, [], f"logging format error: {errors!r}")

    def test_04_default_allowed_reboots_event_name(self):
        fired = []

        class FakeVM:
            allowed_reboots = 0

            def property_is_default(self, prop):
                return prop == "allowed_reboots"

            def fire_event(self, event, **kwargs):
                fired.append((event, kwargs))

        fake_app = types.SimpleNamespace(domains=[FakeVM()])
        qubes.app.Qubes.on_property_set_default_allowed_reboots(
            fake_app,
            "property-set:default_allowed_reboots",
            "default_allowed_reboots",
            newvalue=1,
            oldvalue=0,
        )
        self.assertEqual(
            fired,
            [("property-reset:allowed_reboots", {"name": "allowed_reboots", "oldvalue": 0})],
        )

    def test_05_integ_misc_reboot_wait_event_arg(self):
        waited = []
        tc = object.__new__(misc.TC_06_AnyOS_Misc)
        tc.loop = self.loop
        tc.testvm = mock.Mock()
        tc.testvm.start_time = 100.0
        tc.testvm.shutdown_timeout = 30
        tc.testvm.qrexec_timeout = 30
        tc.testvm.run_service_for_stdio = mock.AsyncMock(return_value=(b"", b""))
        tc._on_event = mock.Mock()

        def fake_wait(event, timeout):
            waited.append(event)
            if event == "domain-start":
                tc.testvm.start_time = 200.0

        tc._wait_for_event = fake_wait
        tc.assertNotEqual = self.assertNotEqual
        tc.reboot(must_start=True)
        self.assertEqual(
            waited,
            [
                "domain-shutdown",
                "domain-pre-start",
                "domain-pre-spawn",
                "domain-spawn",
                "domain-start",
            ],
        )
