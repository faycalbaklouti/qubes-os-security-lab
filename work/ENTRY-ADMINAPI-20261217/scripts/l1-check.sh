#!/bin/bash
# ENTRY-ADMINAPI-20261217 L1: device rights of a GUI domain in the limited mode.
# Runs in perf2bm dom0 under /root/e2e/LOCK. Throwaway qubes only; the policy
# lines rendered for the throwaway GUI qube are removed and the include files
# are restored from a backup at exit (checked by sha256 and rpm -V).
set -u
LANE=ENTRY-ADMINAPI-20261217
D=/root/e2e/$LANE
GUI=e2e-entryadm-gui
WORK=e2e-entryadm-work
PORT=00_14.2
INC=/etc/qubes/policy.d/include
POL=/etc/qubes/policy.d/50-gui-$GUI.policy
STATE=/srv/salt/e2e_entryadm_gui.sls
BOOT=$(cat /proc/sys/kernel/random/boot_id)
run() { printf '\n$ %s\n' "$*"; eval "$*"; }

cleanup() {
  echo
  echo "##### cleanup"
  if qvm-check -q "$WORK" 2>/dev/null; then
    python3 - "$WORK" "$PORT" <<'PY'
import sys, qubesadmin
from qubesadmin.device_protocol import DeviceAssignment, VirtualDevice, Port
app = qubesadmin.Qubes()
vm = app.domains[sys.argv[1]]
for a in list(vm.devices['pci'].get_assigned_devices()):
    vm.devices['pci'].unassign(a)
    print('unassigned', a.backend_domain, a.port_id)
print('assigned after unassign:', [(str(a.backend_domain), a.port_id) for a in vm.devices['pci'].get_assigned_devices()])
PY
  fi
  qvm-check -q --running "$GUI" 2>/dev/null && qvm-shutdown --wait --timeout 90 "$GUI"
  qvm-check -q "$WORK" 2>/dev/null && qvm-remove -f "$WORK"
  qvm-check -q "$GUI" 2>/dev/null && qvm-remove -f "$GUI"
  rm -f "$POL" "$STATE"
  for f in admin-local-rwx admin-local-ro admin-global-rwx admin-global-ro; do
    cp -a "$D/backup/$f" "$INC/$f"
  done
  sha256sum $INC/admin-local-rwx $INC/admin-local-ro $INC/admin-global-rwx $INC/admin-global-ro > "$D/sha256-after.txt"
  if diff -q "$D/backup/sha256-before.txt" "$D/sha256-after.txt"; then echo "include files restored: sha256 identical"; else echo "RESTORE MISMATCH"; fi
  rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines > "$D/rpmV-after.txt" 2>&1
  if diff -q "$D/rpmV-before.txt" "$D/rpmV-after.txt"; then echo "rpm -V output identical to before"; else echo "RPM -V CHANGED"; diff "$D/rpmV-before.txt" "$D/rpmV-after.txt"; fi
  echo "leftover qubes: $(qvm-ls --raw-list 2>/dev/null | grep -c '^e2e-entryadm' || true)"
  echo "$(date -u +%FT%TZ) $LANE END: throwaway qubes removed, policy include files restored (sha256 checked), no package change (boot_id $BOOT)" >> /root/e2e/SWAP.log
}

mkdir -p "$D/backup"
echo "$(date -u +%FT%TZ) $LANE START: limited GUI-domain device check, throwaway qubes $GUI and $WORK, policy lines for $GUI only, no package change (boot_id $BOOT)" >> /root/e2e/SWAP.log
for f in admin-local-rwx admin-local-ro admin-global-rwx admin-global-ro; do cp -a "$INC/$f" "$D/backup/$f"; done
(cd "$INC" && sha256sum $INC/admin-local-rwx $INC/admin-local-ro $INC/admin-global-rwx $INC/admin-global-ro) > "$D/backup/sha256-before.txt"
rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines > "$D/rpmV-before.txt" 2>&1
trap cleanup EXIT

echo "##### environment"
run "hostname; echo boot_id=$BOOT; date -u +%FT%TZ"
run "cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines qubes-core-admin-client"
run "xl info | grep -E '^xen_(version|extra)'; echo KSM run=\$(cat /sys/kernel/mm/ksm/run)"
run "grep -nE 'admin\\.vm\\.device\\.pci\\.(Assign|Attach) ' /etc/qubes/policy.d/90-admin-default.policy"
run "grep -vE '^\\s*(#|\$)' $INC/admin-local-rwx | wc -l"

echo
echo "##### 1. render the shipped GUI-domain macro for a throwaway name, no admin-global-permissions pillar (limited mode)"
cat > "$STATE" <<EOF
{% from "qvm/template-gui.jinja" import gui_common -%}
{{ gui_common('$GUI') }}
EOF
run "cat $STATE"
run "rpm -qf /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja; sha256sum /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja"
run "qubesctl --dom0-only state.sls e2e_entryadm_gui 2>&1 | grep -E '^(Succeeded|Failed|Total)|Result: (True|False)' ; echo \"qubesctl exit code: \${PIPESTATUS[0]}\""
run "grep -n '$GUI' $INC/admin-local-rwx $INC/admin-local-ro $INC/admin-global-rwx $INC/admin-global-ro"
run "grep -n 'admin\\.' $POL"

echo
echo "##### 2. throwaway qubes: the GUI qube and one qube it displays"
run "qvm-create --class AppVM --template fedora-44-xfce --label black --prop netvm= --prop guivm= --prop memory=600 --prop maxmem=0 --prop qrexec_timeout=300 $GUI"
run "qvm-create --class AppVM --template fedora-44-xfce --label blue --prop netvm= --prop guivm=$GUI $WORK"
run "qvm-tags $WORK list | grep guivm"
run "qvm-start $GUI"

echo
echo "##### 3. controls from the GUI qube (limited mode is in effect, scope holds for targets)"
run "echo -n 'name=e2e-entryadm-x label=red' | qvm-run -p $GUI 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' | tr '\\0' ' '; echo \"rc=\${PIPESTATUS[1]}\""
run "qvm-run -p $GUI 'qrexec-client-vm default-dvm admin.vm.device.pci.Assigned' | tr '\\0' ' '; echo \"rc=\${PIPESTATUS[0]}\""
run "echo -n green | qvm-run -p $GUI 'qrexec-client-vm $WORK admin.vm.property.Set+label' | tr '\\0' ' '; echo \"rc=\${PIPESTATUS[1]}\"; qvm-prefs $WORK label"

echo
echo "##### 4. the GUI qube lists dom0 PCI devices and assigns one to the qube it displays"
run "qvm-run -p $GUI 'qrexec-client-vm dom0 admin.vm.device.pci.Available+$PORT' | tr '\\0' '\\n' | head -c 400; echo"
python3 - "$WORK" "$PORT" "$D/assign-payload.bin" <<'PY'
import sys, qubesadmin
from qubesadmin.device_protocol import DeviceAssignment
app = qubesadmin.Qubes()
dev = app.domains['dom0'].devices['pci'][sys.argv[2]]
a = DeviceAssignment(dev, frontend_domain=app.domains[sys.argv[1]], mode='required')
data = a.serialize()
open(sys.argv[3], 'wb').write(data)
print('\n# payload built with the stock qubesadmin classes, as qvm-pci attach --persistent sends it:')
print(data.decode())
PY
run "qvm-run -p $GUI 'cat > /tmp/assign-payload' < $D/assign-payload.bin"
run "qvm-run -p $GUI 'qrexec-client-vm $WORK admin.vm.device.pci.Assign+dom0+$PORT < /tmp/assign-payload' | od -c | head -3; echo \"rc=\${PIPESTATUS[0]}\""

echo
echo "##### 5. dom0 view after the call"
run "python3 -c \"import qubesadmin; vm=qubesadmin.Qubes().domains['$WORK']; print([(str(a.backend_domain), a.port_id, a.mode.value) for a in vm.devices['pci'].get_assigned_devices()])\""
run "grep -n -B1 -A3 \"port_id='$PORT'\\|id=\\\"$PORT\\\"\\|$PORT\" /var/lib/qubes/qubes.xml | head -12"
run "journalctl -u qubesd --since '-5min' --no-pager | grep -iE 'admin.vm.device.pci.Assign|$GUI' | tail -5"
run "qvm-check --running $WORK; echo 'work running rc='\$?"
