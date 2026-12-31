#!/usr/bin/env python3
"""
Harness for the GuiVM pillar and top files of qubes-mgmt-salt-dom0-virtual-machines.

That repository has no unit test fixtures, so the tests live next to the
patches. Set VM_REPO to a checkout of the repository and run:

    VM_REPO=/path/to/qubes-mgmt-salt-dom0-virtual-machines python3 test_virtual_machines_pillar.py

Only jinja2 and PyYAML are needed, Salt does not have to be installed.
"""

import os
import unittest

import jinja2
import yaml

REPO = os.environ["VM_REPO"]
HASH = "$6$salt$Zr3Y0/hash.of.a.password"
MD5_123456 = "$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11"


def render(name, salt):
    env = jinja2.Environment(loader=jinja2.FileSystemLoader(REPO))
    return env.get_template(name).render(salt=salt)


def pillar_salt(shadow_field):
    return {
        "group.info": lambda group: {"members": ["user"]},
        "cmd.run": lambda cmd: "user:{}:20088:0:99999:7:::".format(
            shadow_field),
    }


def load_top(name):
    with open(os.path.join(REPO, name), encoding="utf-8") as top:
        return yaml.safe_load(top)


class GuiVmPillarTest(unittest.TestCase):
    def test_vnc_pillar_top_targets_the_qube(self):
        base = load_top("pillar/qvm/sys-gui-vnc.top")["base"]
        self.assertEqual(base["sys-gui-vnc"], ["qvm.sys-gui-vnc"])
        self.assertIn("dom0", base)

    def test_password_hash_is_quoted(self):
        for name, key in (("pillar/qvm/sys-gui-gpu.sls", "sys-gui-gpu-vm"),
                          ("pillar/qvm/sys-gui-vnc.sls", "sys-gui-vnc-vm")):
            for field in ("!!", "!$y$j9T$abc$def", "*", "!", HASH):
                with self.subTest(sls=name, shadow=field):
                    pillar = yaml.safe_load(render(name, pillar_salt(field)))
                    self.assertEqual(pillar["qvm"][key]["password-hash"],
                                     field)

    def test_empty_password_has_no_default(self):
        for name, key in (("pillar/qvm/sys-gui-gpu.sls", "sys-gui-gpu-vm"),
                          ("pillar/qvm/sys-gui-vnc.sls", "sys-gui-vnc-vm")):
            with self.subTest(sls=name):
                pillar = yaml.safe_load(render(name, pillar_salt("")))
                value = pillar["qvm"][key]["password-hash"]
                self.assertEqual(value, "!")
                self.assertNotEqual(value, MD5_123456)

    def test_gpu_top_reads_its_own_template_key(self):
        pillar = {"qvm:sys-gui:template": "other-template",
                  "qvm:sys-gui-gpu:template": "debian-13-xfce"}
        salt = {"pillar.get": lambda key, default=None: pillar.get(key,
                                                                    default)}
        base = yaml.safe_load(render("qvm/sys-gui-gpu.top", salt))["base"]
        self.assertEqual(base["debian-13-xfce"], ["qvm.sys-gui-template"])
        self.assertNotIn("other-template", base)


if __name__ == "__main__":
    unittest.main()
