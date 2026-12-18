import builtins
import unittest.mock

import qubes.tests.api_admin

real_open = builtins.open


def failing_guest_type(path, *args, **kwargs):
    if path == "/sys/hypervisor/guest_type":
        raise OSError(5, "Input/output error", path)
    return real_open(path, *args, **kwargs)


class TC_Scratch(qubes.tests.api_admin.AdminAPITestCase):
    def getall_dom0(self):
        response = self.call_mgmt_func(b"admin.vm.property.GetAll", b"dom0")
        lines = response.splitlines()
        print("properties listed:", len(lines))
        print([line for line in lines if line.startswith("virt_mode ")])
        print("virt_mode Get:", repr(self.call_mgmt_func(b"admin.vm.property.Get", b"dom0", b"virt_mode")))
        return lines

    def test_getall_dom0_file_missing(self):
        lines = self.getall_dom0()
        self.assertIn("virt_mode default=True type=str ", lines)
        self.assertIn("name default=True type=str dom0", lines)

    def test_getall_dom0_read_error(self):
        with unittest.mock.patch("builtins.open", side_effect=failing_guest_type):
            lines = self.getall_dom0()
        self.assertIn("virt_mode default=True type=str ", lines)
        self.assertIn("name default=True type=str dom0", lines)
