#!/usr/bin/env python3
"""N2 harness: render templates/libvirt/devices/pci.xml from the pre (e27c86b6)
and post (d6f47cb4) qubes-core-admin trees for a list of option values and report
whether the hostdev gets nostrictreset="yes" / writeFiltering="no".

usage: h_pci_template.py <tree>
"""
import json
import sys
import types

import jinja2

tree = sys.argv[1]
env = jinja2.Environment(loader=jinja2.FileSystemLoader(tree + "/templates"))
tpl = env.get_template("libvirt/devices/pci.xml")
device = types.SimpleNamespace(segment="0000", bus="00", device="14", function="0")

VALUES = [
    "True", "true", "TRUE", "1", "yes", "on", "On",
    "False", "false", "0", "no", "off", "", " true", "true ", "2", "y",
    "t\u0280ue", "\u0131", "tru\u0435", "ON\n", None, True, False, 1, 0,
]
rows = []
for value in VALUES:
    options = {} if value is None else {"no-strict-reset": value, "permissive": value}
    xml = tpl.render(options=options, device=device, power_mgmt=False)
    rows.append(
        {
            "value": repr(value) if value is not None else "<option absent>",
            "nostrictreset": 'nostrictreset="yes"' in xml,
            "write_filtering_off": 'writeFiltering="no"' in xml,
        }
    )
json.dump(rows, sys.stdout, indent=1)
print()
