#!/usr/bin/env python3
"""Apply the EXP-U2-ver minimal fix for finding 03 to a qubes-core-admin checkout (cwd)."""
import sys
p = "templates/libvirt/devices/block.xml"
s = open(p).read()
old = "{%- if options.get('read-only', 'no') == 'yes' %}"
assert old in s
s = s.replace(old, "{%- if options.get('read-only', 'no') == 'yes' or device.mode == 'r' %}")
open(p, "w").write(s)

p = "qubes/ext/block.py"
s = open(p).read()
anchor = '''    @qubes.ext.handler("domain-start")
    async def on_domain_start(self, vm, _event, **_kwargs):
'''
assert anchor in s
new = '''    @qubes.ext.handler("domain-pre-start")
    def on_domain_pre_start(self, vm, _event, **_kwargs):
        # required devices are attached by the libvirt config at startup,
        # so they do not go through pre_attachment_internal()
        for assignment in vm.devices["block"].get_assigned_devices():
            if not assignment.required:
                continue
            for device in assignment.devices:
                if device.attachment:
                    raise qubes.exc.DeviceAlreadyAttached(
                        "Device {!s} already attached to {!s}".format(
                            device, device.attachment
                        )
                    )

'''
s = s.replace(anchor, new + anchor)
open(p, "w").write(s)

if len(sys.argv) > 1 and sys.argv[1] == "tests":
    p = "qubes/tests/devices_block.py"
    s = open(p).read()
    anchor = "    def test_090_on_domain_shutdown_frontend(self):\n"
    assert anchor in s
    test = '''    def test_084_on_pre_start_required_already_attached(self):
        disk = """
                <disk type="block" device="disk">
                    <driver name="phy" />
                    <source dev="/dev/sda" />
                    <target dev="xvdi" />
                    <backenddomain name="sys-usb" />
                </disk>
                """
        back, front = self.added_assign_setup(disk)
        other = TestVM({}, name="other-vm", running=False)
        other.app = back.app
        other.devices["block"] = TestDeviceCollection(
            backend_vm=other, devclass="block"
        )

        exp_dev = qubes.ext.block.BlockDevice(Port(back, "sda", "block"))
        back.devices["block"]._exposed.append(exp_dev)
        assign = DeviceAssignment(
            VirtualDevice(exp_dev.port, exp_dev.device_id), mode="required"
        )
        other.devices["block"]._assigned.append(assign)

        with self.assertRaises(qubes.exc.DeviceAlreadyAttached):
            self.ext.on_domain_pre_start(other, None)

        # free device, or not a required assignment: no objection
        front.libvirt_domain.configure_mock(
            **{"XMLDesc.return_value": domain_xml_template.format("")}
        )
        self.ext.on_domain_pre_start(other, None)
        self.ext.on_domain_pre_start(front, None)

    def test_085_required_read_only_device_xml(self):
        back_vm = TestVM(name="sys-usb", qdb=get_qdb(mode="r"))
        vm = TestVM({}, running=False)
        dev = qubes.ext.block.BlockDevice(Port(back_vm, "sda", "block"))
        # the way templates/libvirt/xen.xml includes a required device
        device_xml = vm.app.env.get_template("libvirt/devices/block.xml").render(
            device=dev, vm=vm, options={"frontend-dev": "xvdi"}
        )
        self.assertIn("<readonly />", device_xml)

'''
    s = s.replace(anchor, test + anchor)
    open(p, "w").write(s)
