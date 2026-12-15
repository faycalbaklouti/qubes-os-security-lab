
import unittest
import lxml.etree
import qubes.device_protocol
import qubes.vm.adminvm
from qubes.tests.vm.qubesvm import TC_90_QubesVM, TestQubesDB


class Probe(TC_90_QubesVM):
    def render(self, mode, options):
        qdb = {
            "/qubes-block-devices/sda": b"",
            "/qubes-block-devices/sda/desc": b"Test device",
            "/qubes-block-devices/sda/size": b"1024000",
            "/qubes-block-devices/sda/mode": mode,
            "/qubes-block-devices/sda/parent": b"",
        }
        dom0 = qubes.vm.adminvm.AdminVM(self.app, None)
        dom0._qdb_connection = TestQubesDB(qdb)
        self.get_vm("dom0", vm=dom0)
        vm = self.get_vm(uuid="7db78950-c467-4863-94d1-af59806384ea")
        vm.netvm = None
        dom0.events_enabled = True
        self.app.vmm.offline_mode = False
        assignment = qubes.device_protocol.DeviceAssignment(
            qubes.device_protocol.VirtualDevice(
                qubes.device_protocol.Port(dom0, "sda", "block")
            ),
            options=options,
            mode="required",
        )
        self.loop.run_until_complete(vm.devices["block"].assign(assignment))
        xml = lxml.etree.XML(vm.create_config_file())
        (stored,) = vm.devices["block"].get_assigned_devices(True)
        for disk in xml.findall("devices/disk"):
            if disk.find("source").get("dev") == "/dev/sda":
                return disk.find("readonly") is not None, dict(stored.options)
        raise AssertionError("sda not in the config")

    def test_probe(self):
        pass


def case(mode, options):
    t = Probe("test_probe")
    t.setUp()
    try:
        return t.render(mode, options)
    finally:
        t.tearDown()
        t.doCleanups()


if __name__ == "__main__":
    for mode, options in [(b"r", {}), (b"w", {}), (b"r", {"read-only": "no"}), (b"w", {"read-only": "yes"}), (b"r", {"frontend-dev": "xvdl"})]:
        try:
            ro, stored = case(mode, dict(options))
            print("REAL-PROBE mode=%s options=%r -> <readonly/> in config: %s; stored options afterwards: %r" % (mode.decode(), options, ro, stored))
        except Exception as e:
            print("REAL-PROBE mode=%s options=%r -> RAISED %s: %s" % (mode.decode(), options, type(e).__name__, str(e)[:200]))
