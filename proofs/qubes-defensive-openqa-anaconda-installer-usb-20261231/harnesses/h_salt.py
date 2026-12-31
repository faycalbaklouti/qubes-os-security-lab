import re
import types

import yaml
from jinja2 import Environment, FileSystemLoader, nodes
from jinja2.ext import Extension

from common import Harness, export_tree, tmpdir

REPO = "qubes-mgmt-salt-dom0-virtual-machines"


class LoadYaml(Extension):
    tags = {"load_yaml"}

    def preprocess(self, source, name, filename=None):
        pattern = re.compile(
            r"\{%-?\s*load_yaml\s+as\s+(\w+)\s*-?%\}(.*?)\{%-?\s*endload\s*-?%\}",
            re.DOTALL)
        return pattern.sub(
            lambda m: "{% set " + m.group(1) + "_raw %}" + m.group(2)
            + "{% endset %}{% set " + m.group(1) + " = " + m.group(1)
            + "_raw | from_yaml %}", source)


def environment(tree):
    env = Environment(loader=FileSystemLoader(tree),
                      extensions=["jinja2.ext.do", LoadYaml])
    env.filters["yaml"] = lambda v, *a, **k: yaml.safe_dump(
        v, default_flow_style=True).strip()
    env.filters["from_yaml"] = yaml.safe_load
    return env


def options(parsed, state, module):
    return {k: v for d in parsed[state][module] if isinstance(d, dict)
            for k, v in d.items()}


def keyboard_replace(tree):
    env = environment(tree)
    parsed = yaml.safe_load(env.get_template("qvm/usb-keyboard.sls").render(
        salt={"pillar.get": lambda k, d=None: d}))
    return options(parsed, "unhide-usb-from-dom0-grub", "file.replace")


def sys_usb_same_qube(tree):
    env = environment(tree)
    pillar = {"qvm:sys-usb:name": "sys-net"}
    grains = {"pci_net_devs": ["00_1f.6"], "pci_usb_devs": ["00_14.0"],
              "kernelparams": []}
    salt = {
        "cmd.shell": lambda c: "fedora-41-xfce",
        "grains.get": lambda k, d=None: list(grains.get(k, d)),
        "pillar.get": lambda k, d=None: pillar.get(k, d),
    }
    parsed = yaml.safe_load(env.get_template("qvm/sys-usb.sls").render(salt=salt))
    return parsed.get("include", []), options(parsed, "sys-net-usb", "qvm.prefs")


def phase(ref):
    tree = tmpdir("salt-")
    export_tree(REPO, ref, tree)
    res = {}
    cfg = keyboard_replace(tree)
    for label, line in (("start", 'GRUB_CMDLINE_LINUX="rd.qubes.hide_all_usb rhgb quiet"'),
                        ("middle", 'GRUB_CMDLINE_LINUX="quiet rd.qubes.hide_all_usb rhgb"'),
                        ("end", 'GRUB_CMDLINE_LINUX="$GRUB_CMDLINE_LINUX rd.qubes.hide_all_usb"'),
                        ("longer", 'GRUB_CMDLINE_LINUX="quiet rd.qubes.hide_all_usb_other"')):
        res[label] = re.sub(cfg["pattern"], cfg["repl"], line) != line
    include, prefs = sys_usb_same_qube(tree)
    res["includes_sys_net"] = "qvm.sys-net" in include
    res["pcidevs"] = prefs["pcidevs"]
    res["strictreset"] = prefs["pci_strictreset"]
    return res


def main():
    h = Harness("qubes-mgmt-salt-dom0-virtual-machines: usb-keyboard and sys-usb states")
    before = phase("origin/main")
    after = phase("HEAD")
    h.check("usb-keyboard unhides when the option follows the opening quote",
            not before["start"], not after["start"])
    h.keep("usb-keyboard unhides in the middle of the line",
           before["middle"], after["middle"])
    h.keep("usb-keyboard unhides after a variable at the end",
           before["end"], after["end"])
    h.check("usb-keyboard leaves a longer option name alone",
            before["longer"], after["longer"])
    h.check("sys-usb in sys-net includes qvm.sys-net for its requisite",
            not before["includes_sys_net"], not after["includes_sys_net"])
    h.check("sys-usb in sys-net passes the NIC with no-strict-reset",
            "00_1f.6" in before["pcidevs"] and before["strictreset"] is False,
            "00_1f.6" in after["pcidevs"] and after["strictreset"] is False)
    h.keep("sys-usb in sys-net still passes the USB controller",
           "00_14.0" in before["pcidevs"], "00_14.0" in after["pcidevs"])
    h.note("the After=qubes-vm@sys-net.service line from "
           "sys-usb-prioritize-autostart was left unchanged: no ordering cycle "
           "was shown, and the same file already has this line for the "
           "default sys-usb")
    h.finish()


if __name__ == "__main__":
    main()
