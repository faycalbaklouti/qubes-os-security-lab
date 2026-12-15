#!/bin/bash
VM=e2e-u18-pv; X=$(xl domid $VM 2>/dev/null); echo "domid=$X virt_mode=$(qvm-prefs $VM virt_mode)"
python3 - "$X" <<'PY'
import sys, xen.lowlevel.xs
xs = xen.lowlevel.xs.xs()
x = sys.argv[1]
for p in ("backend/pci/%s/0/num_devs" % x, "backend/pci/%s/0/dev-0" % x, "backend/pci/%s/0/domain" % x):
    v = xs.read("", p)
    print(p, "->", repr(v), type(v).__name__)
PY
echo "### how qubesd's own code treats xs.read results"
grep -rn 'xs.read(' /usr/lib/python3.13/site-packages/qubes --include=*.py | grep -v tests | head -12
echo "### attached_devices() as qubesd runs it (read-only, qubes.Qubes offline)"
python3 - <<'PY'
import qubes, qubes.ext.pci
app = qubes.Qubes("/var/lib/qubes/qubes.xml", offline_mode=False)
print("attached_devices:", qubes.ext.pci.attached_devices(app))
PY
echo "### assignments and live state of $VM"
qvm-device pci list --assignments $VM; xl pci-list $VM; virsh -c xen:/// dumpxml $VM | grep -c '<hostdev'
