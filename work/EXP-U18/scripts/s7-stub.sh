#!/bin/bash
L=/usr/local/lib/python3.13/site-packages
echo "### $L contents"; ls -la $L | head -30
echo "### qubesteststub/__init__.py"; cat $L/qubesteststub/__init__.py
echo "### who installed it (rpm -qf / pip)"; rpm -qf $L/qubesteststub/__init__.py 2>&1; ls -la --time-style=full-iso $L/qubesteststub/ $L/*.dist-info 2>/dev/null | head
echo "### Admin API view of sys-net assignments"
python3 - <<'PY'
import qubesadmin
app = qubesadmin.Qubes()
vm = app.domains['sys-net']
for a in vm.devices['pci'].get_assigned_devices():
    print("assigned:", a.port_id, a.device_id, a.mode, a.options)
for a in vm.devices['pci'].get_attached_devices():
    print("attached:", a.port_id, a.mode)
PY
