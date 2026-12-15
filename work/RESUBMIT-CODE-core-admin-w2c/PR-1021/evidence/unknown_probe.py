
import lxml.etree
import qubes.device_protocol
import qubes.vm.adminvm
from qubes.tests.vm.qubesvm import TC_90_QubesVM, TestQubesDB


class Probe(TC_90_QubesVM):
    def test_probe(self):
        pass

    def render_unknown(self):
        dom0 = qubes.vm.adminvm.AdminVM(self.app, None)
        dom0._qdb_connection = TestQubesDB({})
        self.get_vm("dom0", vm=dom0)
        vm = self.get_vm(uuid="7db78950-c467-4863-94d1-af59806384ea")
        vm.netvm = None
        dom0.events_enabled = True
        self.app.vmm.offline_mode = False
        assignment = qubes.device_protocol.DeviceAssignment(
            qubes.device_protocol.VirtualDevice(
                qubes.device_protocol.Port(dom0, "sda", "block")
            ),
            options={},
            mode="required",
        )
        self.loop.run_until_complete(vm.devices["block"].assign(assignment))
        (stored,) = vm.devices["block"].get_assigned_devices(True)
        print("UNKNOWN-PROBE devices of the assignment:", [type(d).__name__ for d in stored.devices])
        return vm.create_config_file()


if __name__ == "__main__":
    t = Probe("test_probe")
    t.setUp()
    try:
        xml = t.render_unknown()
        print("UNKNOWN-PROBE create_config_file: ok, %d bytes, sda disk present: %s" % (len(xml), "/dev/sda" in xml))
    except Exception as e:
        print("UNKNOWN-PROBE create_config_file: RAISED %s.%s: %s" % (type(e).__module__, type(e).__name__, str(e)[:160]))
    finally:
        t.tearDown()
        t.doCleanups()
