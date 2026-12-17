#!/bin/bash
# ENTRY-ADMINAPI-20261217-ver: Independent live verification of L1 on bare-metal host 2.
# Runs under /root/e2e/LOCK. Zero package swaps, zero hardware passthrough
# (e2e-admver-work is never started; all test PCI assignments are removed before exit).
set -u
LANE=ENTRY-ADMINAPI-20261217-ver
D=/root/e2e/$LANE
GUI=e2e-admver-gui
WORK=e2e-admver-work
PORT=00_14.2
INC=/etc/qubes/policy.d/include
POL=/etc/qubes/policy.d/50-gui-$GUI.policy
STATE=/srv/salt/e2e_admver_gui.sls
BOOT=$(cat /proc/sys/kernel/random/boot_id)
run() { printf '\n$ %s\n' "$*"; eval "$*"; }

unassign_all() {
  python3 - "$1" <<'PY'
import sys, qubesadmin
app = qubesadmin.Qubes()
if sys.argv[1] in app.domains:
    vm = app.domains[sys.argv[1]]
    for a in list(vm.devices['pci'].get_assigned_devices()):
        vm.devices['pci'].unassign(a)
        print(f"unassigned {sys.argv[1]}: {a.backend_domain}:{a.port_id}")
PY
}

cleanup() {
  echo
  echo "##### cleanup"
  unassign_all "$WORK"
  unassign_all "$GUI"
  qvm-check -q --running "$GUI" 2>/dev/null && qvm-shutdown --wait --timeout 90 "$GUI"
  qvm-check -q "$WORK" 2>/dev/null && qvm-remove -f "$WORK"
  qvm-check -q "$GUI" 2>/dev/null && qvm-remove -f "$GUI"
  rm -f "$POL" "$STATE"
  for f in admin-local-rwx admin-local-ro admin-global-rwx admin-global-ro; do
    if [ -f "$D/backup/$f" ]; then
      cp -a "$D/backup/$f" "$INC/$f"
    fi
  done
  sha256sum "$INC"/admin-local-rwx "$INC"/admin-local-ro "$INC"/admin-global-rwx "$INC"/admin-global-ro > "$D/sha256-after.txt"
  if diff -q "$D/backup/sha256-before.txt" "$D/sha256-after.txt"; then
    echo "include files restored: sha256 identical"
  else
    echo "RESTORE MISMATCH"
    diff -u "$D/backup/sha256-before.txt" "$D/sha256-after.txt"
  fi
  rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines > "$D/rpmV-after.txt" 2>&1
  if diff -q "$D/rpmV-before.txt" "$D/rpmV-after.txt"; then
    echo "rpm -V output identical to before"
  else
    echo "RPM -V CHANGED"
    diff -u "$D/rpmV-before.txt" "$D/rpmV-after.txt"
  fi
  echo "leftover qubes: $(qvm-ls --raw-list 2>/dev/null | grep -c '^e2e-admver' || true)"
  echo "suspended dm: $(dmsetup info -c -o name,attr 2>/dev/null | awk '$2 ~ /s/' | wc -l)"
  echo "$(date -u +%FT%TZ) $LANE END: throwaway qubes removed, policy include files restored (sha256+rpm-V checked), no package change (boot_id $BOOT)" >> /root/e2e/SWAP.log
}

mkdir -p "$D/backup"
echo "$(date -u +%FT%TZ) $LANE START: independent L1 verification (unset, ro, local-ro control), throwaway qubes $GUI and $WORK, policy lines for $GUI only, no package change (boot_id $BOOT)" >> /root/e2e/SWAP.log
for f in admin-local-rwx admin-local-ro admin-global-rwx admin-global-ro; do
  cp -a "$INC/$f" "$D/backup/$f"
done
sha256sum "$INC"/admin-local-rwx "$INC"/admin-local-ro "$INC"/admin-global-rwx "$INC"/admin-global-ro > "$D/backup/sha256-before.txt"
rpm -V qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines > "$D/rpmV-before.txt" 2>&1
trap cleanup EXIT

echo "##### environment"
run "hostname; echo boot_id=$BOOT; date -u +%FT%TZ"
run "cat /etc/qubes-release; rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines qubes-core-admin-client"
run "xl info | grep -E '^xen_(version|extra)'; echo KSM_run=\$(cat /sys/kernel/mm/ksm/run)"
run "rpm -qf /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja; sha256sum /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja"

echo
echo "##### PART 1: fresh limited mode (admin-global-permissions UNSET, per #11323)"
cat > "$STATE" <<EOF
{% from "qvm/template-gui.jinja" import gui_common -%}
{{ gui_common('$GUI') }}
EOF
run "qubesctl --dom0-only state.sls e2e_admver_gui 2>&1 | grep -E '^(Succeeded|Failed|Total)|Result: (True|False)'; echo \"qubesctl rc=\${PIPESTATUS[0]}\""
run "grep -n '$GUI' $INC/admin-local-rwx $INC/admin-local-ro $INC/admin-global-rwx $INC/admin-global-ro || true"

run "qvm-create --class AppVM --template fedora-44-xfce --label black --prop netvm= --prop guivm= --prop memory=600 --prop maxmem=0 --prop qrexec_timeout=300 $GUI"
run "qvm-create --class AppVM --template fedora-44-xfce --label blue --prop netvm= --prop guivm=$GUI $WORK"
run "qvm-tags $WORK list | grep guivm"
run "qvm-start $GUI"

echo
echo "--- Part 1 controls (global write, global read, out-of-scope target all refused) ---"
run "echo -n 'name=e2e-admver-x label=red' | qvm-run -p --no-gui $GUI 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[1]}\""
run "qvm-run -p --no-gui $GUI 'qrexec-client-vm dom0 admin.property.Get+default_kernel' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[0]}\""
run "qvm-run -p --no-gui $GUI 'qrexec-client-vm default-dvm admin.vm.device.pci.Assigned' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[0]}\""

echo
echo "--- Part 1 decisive calls (dom0 PCI list, assign to displayed qube with permissive/no-strict-reset, assign to self, property.Set) ---"
run "qvm-run -p --no-gui $GUI 'qrexec-client-vm dom0 admin.vm.device.pci.Available+$PORT' | tr '\0' '\n' | head -c 350; echo"

python3 - "$WORK" "$GUI" "$PORT" "$D/assign-work.bin" "$D/assign-self.bin" <<'PY'
import sys, qubesadmin
from qubesadmin.device_protocol import DeviceAssignment
app = qubesadmin.Qubes()
dev = app.domains['dom0'].devices['pci'][sys.argv[3]]
a_work = DeviceAssignment(dev, frontend_domain=app.domains[sys.argv[1]], mode='required', options={'permissive': 'True', 'no-strict-reset': 'True'})
open(sys.argv[4], 'wb').write(a_work.serialize())
print("work payload:", a_work.serialize().decode())
a_self = DeviceAssignment(dev, frontend_domain=app.domains[sys.argv[2]], mode='required')
open(sys.argv[5], 'wb').write(a_self.serialize())
print("self payload:", a_self.serialize().decode())
PY

run "qvm-run -p --no-gui $GUI 'cat > /tmp/assign-work' < $D/assign-work.bin"
run "qvm-run -p --no-gui $GUI 'cat > /tmp/assign-self' < $D/assign-self.bin"

run "qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.device.pci.Assign+dom0+$PORT < /tmp/assign-work' | od -c | head -3; echo \"rc=\${PIPESTATUS[0]}\""
run "python3 -c \"import qubesadmin; vm=qubesadmin.Qubes().domains['$WORK']; print('work assigned:', [(str(a.backend_domain), a.port_id, a.mode.value, a.options) for a in vm.devices['pci'].get_assigned_devices()])\""

run "qvm-run -p --no-gui $GUI 'qrexec-client-vm $GUI admin.vm.device.pci.Assign+dom0+$PORT < /tmp/assign-self' | od -c | head -3; echo \"rc=\${PIPESTATUS[0]}\""
run "python3 -c \"import qubesadmin; vm=qubesadmin.Qubes().domains['$GUI']; print('self assigned:', [(str(a.backend_domain), a.port_id, a.mode.value, a.options) for a in vm.devices['pci'].get_assigned_devices()])\""

run "grep -n -C 1 '$PORT' /var/lib/qubes/qubes.xml | head -12"

echo
echo "--- Part 1 local config modifications on displayed qube (virt_mode=hvm, maxmem=0, label=green) ---"
run "echo -n hvm | qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.property.Set+virt_mode' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[1]}\"; qvm-prefs $WORK virt_mode"
run "echo -n 0 | qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.property.Set+maxmem' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[1]}\"; qvm-prefs $WORK maxmem"
run "echo -n green | qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.property.Set+label' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[1]}\"; qvm-prefs $WORK label"

echo
echo "--- Part 1 policy check for admin.vm.device.pci.Attach (evaluated without running hot-attach) ---"
python3 - "$GUI" "$WORK" "$PORT" <<'PY'
import sys
from qrexec.policy import utils, parser
import qubes.api.internal, qubes
app = qubes.Qubes()
sysinfo = qubes.api.internal.SystemInfoCache.get_system_info(app)
pol = utils.PolicyCache(lazy_load=False).get_policy()
for target in [sys.argv[2], sys.argv[1], 'default-dvm']:
    for svc, arg in [
        ('admin.vm.device.pci.Attach', f'+dom0+{sys.argv[3]}'),
        ('admin.vm.device.pci.Assign', f'+dom0+{sys.argv[3]}'),
        ('admin.vm.Console', '+'),
        ('admin.vm.volume.Import', '+private'),
    ]:
        req = parser.Request(svc, arg, sys.argv[1], target, system_info=sysinfo)
        try:
            res = pol.evaluate(req)
            print(f"{svc}{arg} {sys.argv[1]} -> {target}: {type(res).__name__} target={getattr(res, 'target', None)}")
        except parser.AccessDenied as e:
            print(f"{svc}{arg} {sys.argv[1]} -> {target}: DENY")
app.close()
PY

unassign_all "$WORK"
unassign_all "$GUI"

echo
echo "##### PART 2: fresh 'ro' mode (admin-global-permissions: 'ro', never 'rwx', per gui-domain.rst)"
run "qubesctl --dom0-only state.sls e2e_admver_gui pillar='{\"qvm\": {\"$GUI\": {\"admin-global-permissions\": \"ro\"}}}' 2>&1 | grep -E '^(Succeeded|Failed|Total)|Result: (True|False)'; echo \"qubesctl rc=\${PIPESTATUS[0]}\""
run "grep -n '$GUI' $INC/admin-local-rwx $INC/admin-local-ro $INC/admin-global-rwx $INC/admin-global-ro || true"
run "echo -n 'name=e2e-admver-x label=red' | qvm-run -p --no-gui $GUI 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[1]}\""
run "qvm-run -p --no-gui $GUI 'qrexec-client-vm dom0 admin.property.Get+default_kernel' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[0]}\""
run "qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.device.pci.Assign+dom0+$PORT < /tmp/assign-work' | od -c | head -3; echo \"rc=\${PIPESTATUS[0]}\""
run "python3 -c \"import qubesadmin; vm=qubesadmin.Qubes().domains['$WORK']; print('ro-mode work assigned:', [(str(a.backend_domain), a.port_id, a.mode.value) for a in vm.devices['pci'].get_assigned_devices()])\""
unassign_all "$WORK"

echo
echo "##### PART 3: control — move $GUI from admin-local-rwx to admin-local-ro (and clear global-ro)"
for f in admin-local-rwx admin-local-ro admin-global-rwx admin-global-ro; do
  cp -a "$D/backup/$f" "$INC/$f"
done
printf '%s @tag:guivm-%s allow target=dom0\n%s %s allow target=dom0\n' "$GUI" "$GUI" "$GUI" "$GUI" >> "$INC/admin-local-ro"
run "grep -n '$GUI' $INC/admin-local-rwx $INC/admin-local-ro $INC/admin-global-rwx $INC/admin-global-ro || true"
run "qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.device.pci.Assign+dom0+$PORT < /tmp/assign-work' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[0]}\""
run "echo -n blue | qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.property.Set+label' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[1]}\""
run "qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.Shutdown' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[0]}\""
run "qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.property.Get+label' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[0]}\""
run "qvm-run -p --no-gui $GUI 'qrexec-client-vm $WORK admin.vm.CurrentState' | tr '\0' ' '; echo \"rc=\${PIPESTATUS[0]}\""
run "qvm-check --running $WORK; echo work_running_rc=\$?"
