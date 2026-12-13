#!/bin/bash
# EXP-U18 S5: where do the re-appearing assignments come from?
say(){ echo; echo "### $(date -u +%H:%M:%S) $*"; }
P=/usr/lib/python3.13/site-packages/qubes
say "qubesd journal 23:25:00-23:27:30"
journalctl -u qubesd --since '2026-12-12 23:25:00' --until '2026-12-12 23:27:30' --no-pager -o short-iso | grep -v 'pam_unix' | cut -c1-300
say "lab-local modifications? rpm -V qubes-core-dom0 qubes-core-dom0-linux libvirt-daemon-driver-libxl"
rpm -V qubes-core-dom0 qubes-core-dom0-linux libvirt-daemon-driver-libxl xen-libs 2>&1 | head -20; echo "(rpm -V done)"
ls -la /etc/libvirt/hooks 2>&1 | head; ls /etc/qubes/ 2>&1 | head -30
grep -rIl 'qvm-device\|qvm-pci\|devices.pci\|device.pci' /etc /usr/local /root/.bashrc 2>/dev/null | grep -v '^/etc/qubes-rpc' | head
python3 - <<'PY'
import importlib.metadata as m
eps = m.entry_points(group='qubes.ext')
print("qubes.ext entry points:", len(eps))
for e in eps:
    if not e.value.startswith('qubes.ext.'): print("  NON-STANDARD:", e.name, e.value)
PY
say "code paths that add to an AssignedCollection (_set.add) or call .assign("
grep -rn '_set.add\|\.devices\[.*\]\.assign(\|devices\[devclass\]\.assign\|load_assignment\|\.assign(' $P --include=*.py | grep -v '/tests/' | head -30
say "libvirt persistent (inactive) vs live XML hostdev count for sys-net"
virsh -c xen:/// dumpxml --inactive sys-net | grep -c '<hostdev' | sed 's/^/inactive: /'
virsh -c xen:/// dumpxml sys-net | grep -c '<hostdev' | sed 's/^/live: /'
