#!/usr/bin/python3
"""asg.py show|clear: list or remove the device assignments of the rcmw2-* test
qubes (and dom0), read fresh from qubesd. Lane RESUBMIT-CODE-manager-w2."""
import sys
import qubesadmin

app = qubesadmin.Qubes()
CLASSES = ("block", "pci", "mic", "usb")


def rows():
    for vm in sorted(app.domains, key=lambda v: v.name):
        if not (vm.name.startswith("rcmw2") or vm.name == "dom0"):
            continue
        for cls in CLASSES:
            try:
                assigned = list(vm.devices[cls].get_assigned_devices())
            except Exception:  # pylint: disable=broad-except
                continue
            for a in assigned:
                yield vm, cls, a


cmd = sys.argv[1]
if cmd == "show":
    n = 0
    for vm, cls, a in rows():
        n += 1
        opts = ",".join(f"{k}={v}" for k, v in sorted(a.options.items())) or "-"
        print(
            f"  {vm.name:<14} {cls:<5} {a.backend_domain}:{a.port_id}:{a.device_id}"
            f"  mode={a.mode.value}  options={opts}"
        )
    if not n:
        print("  (no assignments)")
elif cmd == "clear":
    for vm, cls, a in list(rows()):
        vm.devices[cls].unassign(a)
    print("  (all test assignments removed)")
