#!/bin/bash
S=/usr/lib/python3.13/site-packages
P=$S/qubes
echo "### non-core extension modules"; python3 - <<'PY'
import importlib.metadata as m, importlib.util
for e in m.entry_points(group='qubes.ext'):
    if e.value.startswith('qubes.ext.'): continue
    mod = e.value.split(':')[0]
    spec = importlib.util.find_spec(mod)
    print(e.name, mod, spec.origin if spec else None)
PY
echo "### grep assign/_set/load_assignment in every qubes-related package"
grep -rn --include=*.py -E '\.assign\(|_set\.add|load_assignment|update_required|DeviceAssignment\(' $S/qubesteststub* $S/qubesusbproxy $S/qubeswhonix* $S/qubesguidaemon $S/qubesappmenusext* $S/qubeskicksecure* 2>/dev/null | head -20
echo "### qubesteststub"; ls $S | grep -i teststub; cat $S/qubesteststub/__init__.py 2>/dev/null | head -60
echo "### xen.xml template: pci devices loop"
grep -n -i -B2 -A12 'devices.pci\|devices\[.pci.\]' /usr/share/qubes/templates/libvirt/xen.xml | head -60
echo "### callers of _update_libvirt_domain / create_config_file in qubesvm.py"
grep -n '_update_libvirt_domain\|def create_config_file\|libvirt_conn.defineXML' $P/vm/qubesvm.py $P/vm/*.py $P/ext/*.py | head -30
echo "### devices.py get_assigned_devices body"
sed -n '/    def get_assigned_devices/,/    def get_exposed_devices/p' $P/devices.py | head -45
