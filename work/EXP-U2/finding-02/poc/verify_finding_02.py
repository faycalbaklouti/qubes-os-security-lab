#!/usr/bin/env python3
"""
Defensive configuration & filter invariant verification for EXP-U2-02:
Verify that dom0 LVM global_filter rejects untrusted VM block devices
(/dev/loop*, /dev/zd*, /dev/xvd*, /dev/mapper/*@crypt, /dev/mapper/vm-volatile-*,
/dev/mapper/snapshot-*, /dev/mapper/origin-*) and that Qubes ignore udev rules
also mark ignored VM block devices with UDISKS_IGNORE="1".
"""
import pathlib
import re
import subprocess
import tempfile
import unittest

import os
ADMIN_LINUX_DIR = pathlib.Path(os.environ.get("QUBES_ADMIN_LINUX_DIR", "/srv/qubes-lab/repos/qubes-core-admin-linux"))


def extract_lvm_global_filter_from_spec(spec_text: str) -> list[str]:
    """Simulate %post application on a stock Fedora 41 lvm.conf snippet and
    validate with real /usr/sbin/lvmconfig."""
    stock_lvm_conf = """config {
}
devices {
\t# global_filter = [ "a|.*|" ]
\tscan_lvs = 0
}
activation {
\t# thin_pool_autoextend_threshold = 100
}
"""
    with tempfile.TemporaryDirectory() as td:
        conf_path = pathlib.Path(td) / "lvm.conf"
        conf_path.write_text(stock_lvm_conf, encoding="utf-8")
        helper = ADMIN_LINUX_DIR / "system-config" / "qubes-lvm-filter-setup"
        if helper.exists():
            subprocess.run(
                ["bash", str(helper), str(conf_path)],
                check=True,
                capture_output=True,
                text=True,
            )
        import os
        env = {**os.environ, "LVM_SYSTEM_DIR": td}
        out = subprocess.run(
            ["lvmconfig", "--type", "full", "devices/global_filter"],
            env=env,
            check=True,
            capture_output=True,
            text=True,
        ).stdout
        subprocess.run(
            ["lvmconfig", "--validate"],
            env=env,
            check=True,
            capture_output=True,
            text=True,
        )
    # Parse global_filter=["r|...|","a|.*|"]
    if not out.strip():
        return ["a|.*|"]
    m = re.search(r"global_filter=\[(.*)\]", out.strip())
    assert m, f"Unexpected lvmconfig output: {out}"
    return [tok.strip().strip("\"") for tok in m.group(1).split(",") if tok.strip()]


def lvm_filter_accepts(rules: list[str], devpath: str) -> bool:
    for rule in rules:
        action, sep = rule[0], rule[1]
        pattern = rule[2 : rule.rfind(sep)]
        if re.search(pattern, devpath):
            return action == "a"
    return True


class TestExpU2Finding02(unittest.TestCase):
    def test_1_lvm_global_filter_rejects_untrusted_vm_devices_and_accepts_host_pvs(self):
        spec_text = (ADMIN_LINUX_DIR / "rpm_spec" / "core-dom0-linux.spec.in").read_text()
        rules = extract_lvm_global_filter_from_spec(spec_text)

        untrusted_vm_devices = [
            "/dev/loop0",
            "/dev/loop15",
            "/dev/zd0",
            "/dev/zd16p1",
            "/dev/xvda",
            "/dev/xvdi",
            "/dev/mapper/qubes_dom0-vm--untrusted--volatile@crypt",
            "/dev/mapper/vm-volatile-untrusted-crypt@volatile",
            "/dev/mapper/snapshot-fd00:123-fd00:124",
            "/dev/mapper/origin-fd00:123",
        ]
        for dev in untrusted_vm_devices:
            self.assertFalse(
                lvm_filter_accepts(rules, dev),
                f"Untrusted VM block device {dev} was accepted by dom0 LVM global_filter {rules}",
            )

        legitimate_host_pvs = [
            "/dev/nvme0n1p4",
            "/dev/sda2",
            "/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e",
            "/dev/md127",
        ]
        for dev in legitimate_host_pvs:
            self.assertTrue(
                lvm_filter_accepts(rules, dev),
                f"Legitimate host PV {dev} was rejected by dom0 LVM global_filter {rules}",
            )

    def test_2_udev_ignore_rules_set_udisks_ignore_on_vm_volumes(self):
        r00 = (ADMIN_LINUX_DIR / "system-config" / "00-qubes-ignore-devices.rules").read_text()
        r11 = (ADMIN_LINUX_DIR / "system-config" / "11-qubes-ignore-zvol-devices.rules").read_text()
        r12 = (ADMIN_LINUX_DIR / "system-config" / "12-qubes-ignore-lvm-devices.rules").read_text()
        for name, content in [
            ("00-qubes-ignore-devices.rules", r00),
            ("11-qubes-ignore-zvol-devices.rules", r11),
            ("12-qubes-ignore-lvm-devices.rules", r12),
        ]:
            self.assertIn(
                "ENV{UDISKS_IGNORE}=\"1\"",
                content,
                f"{name} does not hide ignored Qubes VM devices from udisks2 in dom0",
            )


if __name__ == "__main__":
    unittest.main(verbosity=2)
