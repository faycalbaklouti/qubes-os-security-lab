#!/usr/bin/python3
"""No-GUI check of the installed qubes-device-agent target list (lane EXP-U14-ver).

Builds the list model exactly as AttachmentConfirmationWindow does, from a request
shaped like the one qubesd sends (qubes/ext/utils.py, _do_confirm_device_attachment):
"targets" are plain qube names; "icons" has one entry per qube, with DispVM-class
qubes under "@dispvm:<name>". Prints, per entry, the name that would be sent back
and whether the window accepts it (the same whitelist test as the window uses).
Evidence tier: real installed class in a harness, not the live prompt.
"""
import hashlib

import qui.tools.qubes_device_agent as agent

with open(agent.__file__, "rb") as fh:
    print(f"  code under test: {agent.__file__} sha256={hashlib.sha256(fh.read()).hexdigest()[:16]}")

targets = ["e2e-u14-disp", "e2e-u14-a"]
icons = {"dom0": "adminvm-black", "e2e-u14-a": "appvm-gray", "@dispvm:e2e-u14-disp": "dispvm-gray"}
entries_info = {name: {"icon": icon} for name, icon in icons.items()}
options = {
    name: " " + opts
    for vm_data in targets
    for name, _, opts in (vm_data.partition(" "),)
}
print(f"  request: targets={targets} icons={sorted(icons)}")
modeler = agent.VMAndPortListModeler(options, entries_info)
for display, entry in modeler._entries.items():  # pylint: disable=protected-access
    api_name = entry["api_name"]
    print(
        f"  entry {display!r}: returns {api_name!r}; accepted by the window: "
        f"{api_name in options}; accepted by qubesd (name in targets): {api_name in targets}"
    )
