#!/usr/bin/env python3
"""Check patch 0020 of qubes-core-libvirt against the libvirt it is applied to.

Usage: REPO_DIR=<qubes-core-libvirt checkout> LIBVIRT_REPO=<libvirt git clone
with the tag v<version>> python3 libvirt_patch_harness.py
"""
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO_DIR = Path(os.environ["REPO_DIR"])
LIBVIRT_REPO = os.environ["LIBVIRT_REPO"]
FILES = [
    "include/libvirt/libvirt-domain.h",
    "src/libvirt-domain.c",
    "src/libxl/libxl_domain.c",
    "tools/virsh-domain-event.c",
]


class Patch0020(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        version = (REPO_DIR / "version").read_text().strip()
        cls._tmp = tempfile.TemporaryDirectory()
        cls.tree = Path(cls._tmp.name)
        archive = subprocess.run(
            ["git", "-C", LIBVIRT_REPO, "archive", f"v{version}", *FILES],
            check=True, capture_output=True,
        ).stdout
        subprocess.run(["tar", "-x", "-C", str(cls.tree)], input=archive, check=True)
        subprocess.run(
            ["git", "apply", str(REPO_DIR / "0020-libxl-Propagate-reboot-stopped-reason.patch")],
            cwd=cls.tree, check=True,
        )

    @classmethod
    def tearDownClass(cls):
        cls._tmp.cleanup()

    def stopped_enum(self):
        header = (self.tree / "include/libvirt/libvirt-domain.h").read_text()
        return re.search(
            r"typedef enum \{\n(?:(?!typedef).)*?VIR_DOMAIN_EVENT_STOPPED_SHUTDOWN.*?"
            r"\} virDomainEventStoppedDetailType;", header, re.S).group(0)

    def test_reboot_is_below_the_last_value(self):
        source = f"""
#define VIR_ENUM_SENTINELS 1
{self.stopped_enum()}
_Static_assert(VIR_DOMAIN_EVENT_STOPPED_REBOOT < VIR_DOMAIN_EVENT_STOPPED_LAST,
               "REBOOT is not below LAST");
int main(void) {{ return 0; }}
"""
        build = self.tree / "enum_test"
        proc = subprocess.run(
            ["gcc", "-Wall", "-Wextra", "-Werror", "-x", "c", "-", "-o", str(build)],
            input=source, capture_output=True, text=True,
        )
        self.assertEqual(proc.returncode, 0, proc.stderr)

    def test_virsh_has_a_name_for_every_value(self):
        source = (self.tree / "tools/virsh-domain-event.c").read_text()
        table = re.search(
            r"VIR_ENUM_IMPL\(virshDomainEventStopped,(.*?)\);", source, re.S).group(1)
        names = re.findall(r'N_\("', table)
        values = re.findall(r"VIR_DOMAIN_EVENT_STOPPED_\w+ = \d+,", self.stopped_enum())
        self.assertEqual(len(names), len(values))


if __name__ == "__main__":
    unittest.main(verbosity=2)
