
import unittest
import qubes.ext.block
import qubes.tests
from qubes.device_protocol import Port
from qubes.tests.devices_block import TestVM, get_qdb, domain_xml_template

DISK = (
    '<disk type="block" device="disk">\n'
    '    <driver name="phy" />\n'
    '    <source dev="/dev/sda" />\n'
    '    <target dev="xvdi" />\n'
    '    <backenddomain name="sys-usb" />\n'
    '    <script path="/etc/xen/scripts/qubes-block" />\n'
    "</disk>"
)


class TC(qubes.tests.QubesTestCase):
    def setUp(self):
        super().setUp()
        self.ext = qubes.ext.block.BlockDeviceExtension()

    def front(self, back_vm):
        vm = TestVM({}, domain_xml=domain_xml_template.format(DISK))
        vm.app.domains["test-vm"] = vm
        vm.app.domains["sys-usb"] = back_vm
        vm.app.domains[0] = vm.app.domains["dom0"] = TestVM({}, name="dom0")
        return vm

    def test_1_detach_writable_reads(self):
        back_vm = TestVM(name="sys-usb", qdb=get_qdb(mode="w"))
        reads = []
        orig = back_vm.untrusted_qdb.read
        back_vm.untrusted_qdb.read = lambda key: (reads.append(key), orig(key))[1]
        vm = self.front(back_vm)
        self.ext.on_device_pre_detached_block(vm, "", Port(back_vm, "sda", "block"))
        xml = vm.libvirt_domain.detachDevice.call_args[0][0]
        print("PROBE 1 writable detach: xml equals attached xml:", xml == DISK, "| QubesDB reads:", reads)

    def test_2_detach_writable_backend_now_ro(self):
        back_vm = TestVM(name="sys-usb", qdb=get_qdb(mode="r"))
        vm = self.front(back_vm)
        self.ext.on_device_pre_detached_block(vm, "", Port(back_vm, "sda", "block"))
        xml = vm.libvirt_domain.detachDevice.call_args[0][0]
        print("PROBE 2 attached writable, backend now mode=r: xml equals attached xml:", xml == DISK, "| has <readonly />:", "<readonly />" in xml)

    def test_3_detach_writable_backend_qdb_none(self):
        back_vm = TestVM(name="sys-usb", qdb=get_qdb(mode="w"))
        vm = self.front(back_vm)
        back_vm.untrusted_qdb = None
        try:
            self.ext.on_device_pre_detached_block(vm, "", Port(back_vm, "sda", "block"))
            print("PROBE 3 backend QubesDB None: ok, detachDevice called:", vm.libvirt_domain.detachDevice.called)
        except Exception as e:
            print("PROBE 3 backend QubesDB None: RAISED", type(e).__module__ + "." + type(e).__name__, str(e)[:120], "| detachDevice called:", vm.libvirt_domain.detachDevice.called, "| cache:", {k: dict(v) for k, v in self.ext.devices_cache.items()})


if __name__ == "__main__":
    unittest.main(verbosity=0)
