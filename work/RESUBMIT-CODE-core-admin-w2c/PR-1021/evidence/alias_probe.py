
import qubes.device_protocol as dp
from unittest import mock
vm = mock.Mock()
vm.name = "sys-usb"
v = dp.VirtualDevice(dp.Port(vm, "sda", "block"))
for opts in ({}, {"frontend-dev": "xvdi"}):
    a = dp.DeviceAssignment(v, options=dict(opts), mode="required")
    c = a.clone(device=v)
    c.options["read-only"] = "no"
    print("stored options %r: clone shares the dict: %s; stored options after the clone was changed: %r" % (opts, c.options is a.options, a.options))
