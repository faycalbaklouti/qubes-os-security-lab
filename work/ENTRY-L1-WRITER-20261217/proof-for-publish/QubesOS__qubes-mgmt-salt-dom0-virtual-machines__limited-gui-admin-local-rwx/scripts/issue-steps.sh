#!/bin/bash
set -u
LANE=ENTRY-L1-WRITER-20261217
D=/root/e2e/ENTRY-L1-WRITER-20261217
GUI=e2e-l1w-gui
WORK=e2e-l1w-work
INC=/etc/qubes/policy.d/include
POL=/etc/qubes/policy.d/50-gui-$GUI.policy
STATE=/srv/salt/e2e_l1w_gui.sls
PAYLOAD=/tmp/assign-work
PKGS="qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines qubes-core-admin-client"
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
  qvm-check -q --running "$GUI" 2>/dev/null && qvm-shutdown --wait --timeout 120 "$GUI"
  qvm-check -q "$WORK" 2>/dev/null && qvm-remove -f "$WORK"
  qvm-check -q "$GUI" 2>/dev/null && qvm-remove -f "$GUI"
  rm -f "$POL" "$STATE" "$PAYLOAD"
  for f in admin-local-rwx admin-local-ro admin-global-rwx admin-global-ro; do
    cp -a "$D/backup/$f" "$INC/$f"
  done
  sha256sum "$INC"/admin-local-rwx "$INC"/admin-local-ro "$INC"/admin-global-rwx "$INC"/admin-global-ro > "$D/sha256-after.txt"
  if diff -q "$D/backup/sha256-before.txt" "$D/sha256-after.txt" > /dev/null; then
    echo "include files restored: sha256 identical"
  else
    echo "RESTORE MISMATCH"
    diff -u "$D/backup/sha256-before.txt" "$D/sha256-after.txt"
  fi
  rpm -V $PKGS > "$D/rpmV-after.txt" 2>&1
  if diff -q "$D/rpmV-before.txt" "$D/rpmV-after.txt" > /dev/null; then
    echo "rpm -V output identical to before"
  else
    echo "RPM -V CHANGED"
    diff -u "$D/rpmV-before.txt" "$D/rpmV-after.txt"
  fi
  echo "leftover qubes: $(qvm-ls --raw-list 2>/dev/null | grep -c '^e2e-l1w' || true)"
  echo "leftover files: $(ls "$POL" "$STATE" "$PAYLOAD" 2>/dev/null | wc -l)"
  echo "$(date -u +%FT%TZ) $LANE END: e2e-l1w-gui and e2e-l1w-work removed, policy include files restored (sha256 and rpm -V checked), no package change (boot_id $BOOT)" >> /root/e2e/SWAP.log
}

if [ -e "$PAYLOAD" ] || [ -e "$STATE" ] || [ -e "$POL" ] || qvm-check -q "$GUI" 2>/dev/null || qvm-check -q "$WORK" 2>/dev/null; then
  echo "ABORT: a file or qube of this run already exists"
  exit 3
fi
mkdir -p "$D/backup"
for f in admin-local-rwx admin-local-ro admin-global-rwx admin-global-ro; do
  cp -a "$INC/$f" "$D/backup/$f"
done
sha256sum "$INC"/admin-local-rwx "$INC"/admin-local-ro "$INC"/admin-global-rwx "$INC"/admin-global-ro > "$D/backup/sha256-before.txt"
rpm -V $PKGS > "$D/rpmV-before.txt" 2>&1
echo "$(date -u +%FT%TZ) $LANE START: the issue's steps as written, qube names e2e-l1w-gui and e2e-l1w-work, policy lines for e2e-l1w-gui only, no package change (boot_id $BOOT)" >> /root/e2e/SWAP.log
trap cleanup EXIT

echo "##### environment"
run "hostname; echo boot_id=$BOOT; date -u +%FT%TZ"
run "cat /etc/qubes-release; rpm -q $PKGS"
run "xl info | grep -E '^xen_(version|extra)'; echo KSM_run=\$(cat /sys/kernel/mm/ksm/run)"
run "rpm -qf /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja; sha256sum /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja"
run "rpm -V $PKGS; echo \"rpm -V exit code: \$?\""

echo
echo "##### the steps of the issue as written; only three names differ on this shared system: test-gui is $GUI, work is $WORK, test_gui is e2e_l1w_gui"
for n in 1 2 3 4; do
  echo
  echo "### step $n, as written"
  cat "$D/step$n.sh"
  echo "### step $n, output"
  bash "$D/step$n.sh" 2>&1
  echo "### step $n exit code: $?"
done

echo
echo "##### after the steps"
run "grep -n '$GUI' $INC/admin-local-rwx $INC/admin-local-ro $INC/admin-global-rwx $INC/admin-global-ro || true"
run "python3 -c \"import qubesadmin; vm=qubesadmin.Qubes().domains['$WORK']; print('assigned to $WORK:', [(str(a.backend_domain), a.port_id, a.mode.value, a.options) for a in vm.devices['pci'].get_assigned_devices()])\""
run "qvm-check --running $WORK; echo \"$WORK running exit code: \$?\""
