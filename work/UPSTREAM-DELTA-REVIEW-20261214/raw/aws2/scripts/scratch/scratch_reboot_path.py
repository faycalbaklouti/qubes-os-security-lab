"""Scratch check, not for upstream. Records what QubesVM._domain_stopped_coro() does at
qubes-core-admin main e4f81ba1 for libvirt STOPPED events, using the repo's own test helpers and
its libvirt stub (test-packages/libvirt.py). Evidence tier: source-bound unit harness, not a live system."""
import asyncio
import unittest.mock as mock

import libvirt

import qubes.tests
import qubes.tests.vm.qubesvm as tq

REBOOT = 8  # VIR_DOMAIN_EVENT_STOPPED_REBOOT, value from qubes-core-libvirt 0020-libxl-Propagate-reboot-stopped-reason.patch
SHUTDOWN = libvirt.VIR_DOMAIN_EVENT_STOPPED_SHUTDOWN


class TC_Scratch_StopPath(tq.QubesVMTestsMixin, qubes.tests.QubesTestCase):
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
        # state right after a successful start(): a stop event is expected
        vm._domain_stopped_event_received = False
        vm._domain_stopped_event_handled = False
        vm._id = 42
        return vm

    def _stop(self, vm, detail):
        async def go():
            vm.on_libvirt_domain_stopped(detail=detail)
            tasks = [t for t in asyncio.all_tasks() if t is not asyncio.current_task()]
            res = await asyncio.gather(*tasks, return_exceptions=True)
            await asyncio.sleep(0)
            return res

        res = self.loop.run_until_complete(go())
        print("  result=%r fired=%r destroy_calls=%d _id=%d waiter=%r save_mem=%d start=%d" % (
            res, self.fired, self.dom.destroy.call_count, vm._id, self.waiter,
            vm.save_mem.await_count, vm.start.call_count))
        return res

    def test_1_stub_has_no_reboot_constant(self):
        print("\n[1] repo stub test-packages/libvirt.py: has VIR_DOMAIN_EVENT_STOPPED_REBOOT =",
              hasattr(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT"))
        self.assertFalse(hasattr(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT"))

    def test_2_outdated_libvirt_plain_shutdown(self):
        print("\n[2] libvirt module without the constant, detail=SHUTDOWN (any normal qube stop):")
        vm = self._vm()
        res = self._stop(vm, SHUTDOWN)
        self.assertTrue(any(isinstance(r, AttributeError) for r in res))
        self.assertEqual(self.fired, [])
        self.assertEqual(vm._id, 42)

    def test_3_reboot_detail_as_merged(self):
        print("\n[3] libvirt module WITH the constant (=8), detail=REBOOT, code as merged:")
        vm = self._vm()
        with mock.patch.object(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT", REBOOT, create=True):
            res = self._stop(vm, REBOOT)
        errs = [r for r in res if isinstance(r, AttributeError)]
        self.assertTrue(errs)
        self.assertIn("_check_reboot_counter", str(errs[0]))
        self.assertEqual(self.fired, [])           # domain-stopped / domain-shutdown never fire
        self.assertEqual(self.dom.destroy.call_count, 0)  # the preserved domain is not destroyed
        self.assertEqual(vm._id, 42)               # cached xid stays
        self.assertTrue(vm._domain_stopped_event_handled)

    def test_4_control_shutdown_with_constant(self):
        print("\n[4] control: constant present, detail=SHUTDOWN:")
        vm = self._vm()
        with mock.patch.object(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT", REBOOT, create=True):
            res = self._stop(vm, SHUTDOWN)
        self.assertFalse(any(isinstance(r, BaseException) for r in res))
        self.assertEqual(self.fired, ["domain-stopped", "domain-shutdown"])
        self.assertEqual(self.dom.destroy.call_count, 0)
        self.assertEqual(vm._id, -1)

    def test_5_intended_behaviour_default_off(self):
        print("\n[5] method name aliased to the defined one, allowed_reboots default (0), detail=REBOOT:")
        vm = self._vm()
        vm._check_reboot_counter = vm._check_and_increment_reboot_counter
        with mock.patch.object(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT", REBOOT, create=True):
            res = self._stop(vm, REBOOT)
        self.assertFalse(any(isinstance(r, BaseException) for r in res))
        self.assertEqual(self.fired, ["domain-stopped", "domain-shutdown"])
        self.assertEqual(self.dom.destroy.call_count, 1)
        self.assertEqual(vm.start.call_count, 0)
        self.assertEqual(vm._id, -1)

    def test_6_intended_behaviour_opt_in_once(self):
        print("\n[6] method name aliased, allowed_reboots=1, two REBOOT stops in a row:")
        vm = self._vm()
        vm._check_reboot_counter = vm._check_and_increment_reboot_counter
        vm.allowed_reboots = 1
        with mock.patch.object(libvirt, "VIR_DOMAIN_EVENT_STOPPED_REBOOT", REBOOT, create=True):
            self._stop(vm, REBOOT)
            self.assertEqual(vm.start.call_count, 1)
            self.assertEqual(vm.save_mem.await_count, 1)
            self.assertEqual(self.dom.destroy.call_count, 1)
            self.assertEqual(vm.allowed_reboots_counter, 1)
            # what start() does before the next stop event
            vm._domain_stopped_event_received = False
            vm._domain_stopped_event_handled = False
            vm._id = 43
            self.fired.clear()
            self._stop(vm, REBOOT)
        self.assertEqual(vm.start.call_count, 1)      # not restarted a second time
        self.assertEqual(self.dom.destroy.call_count, 2)
        self.assertEqual(vm.allowed_reboots_counter, 0)
