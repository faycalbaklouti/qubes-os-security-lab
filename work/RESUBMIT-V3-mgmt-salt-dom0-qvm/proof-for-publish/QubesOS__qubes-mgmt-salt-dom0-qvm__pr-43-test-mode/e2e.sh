#!/bin/bash
# End-to-end run for qubes-mgmt-salt-dom0-qvm#43 (test mode in qvm.prefs / qvm.devices).
# Runs in dom0 under flock on /root/e2e/LOCK. Arms: stock, patched, reverted (stock reinstalled).
set -u
D=/root/e2e/RV3QVM
Q=e2e-rv3qvm-work
PCI=00_1f.3
LANE=RESUBMIT-V3-mgmt-salt-dom0-qvm
STOCK=$D/qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.noarch.rpm
FIXED=$D/qubes-mgmt-salt-dom0-qvm-4.3.8-2.rv3testmode.fc41.noarch.rpm
LOGS=$D/logs
mkdir -p $LOGS
BOOT=$(cat /proc/sys/kernel/random/boot_id)
swaplog() { echo "$(date -u +%FT%TZ) $LANE $*" >> /root/e2e/SWAP.log; }

state() {
    python3 - "$Q" <<'PY'
import sys, qubesadmin
vm = qubesadmin.Qubes().domains[sys.argv[1]]
print('default_dispvm=%r (is default: %s) pci assigned=%s' % (
    getattr(vm.default_dispvm, 'name', vm.default_dispvm),
    vm.property_is_default('default_dispvm'),
    [str(a.port_id) for a in vm.devices['pci'].get_assigned_devices()]))
PY
}

reset_qube() {
    qvm-prefs $Q default_dispvm default-dvm
    python3 - "$Q" <<'PY'
import sys, qubesadmin
vm = qubesadmin.Qubes().domains[sys.argv[1]]
for a in list(vm.devices['pci'].get_assigned_devices()):
    vm.devices['pci'].unassign(a)
PY
}

run() {
    # run one qubesctl call; full output to the arm log, a short line to stdout
    local label=$1; shift
    echo "--- $label: qubesctl --dom0-only $* ---"
    qubesctl --dom0-only "$@"
    echo "AFTER $label -> $(state)"
}

header() {
    echo "# host=dom0 boot_id=$BOOT date=$(date -u +%FT%TZ)"
    echo "# package: $(rpm -q qubes-mgmt-salt-dom0-qvm)"
    echo "# sha256: $(sha256sum /srv/salt/_modules/ext_module_qvm.py)"
    echo "# sha256 cached: $(sha256sum /var/cache/salt/minion/extmods/modules/ext_module_qvm.py 2>/dev/null)"
    echo "# $(rpm -q python3-qubesadmin salt qubes-mgmt-salt)"
}

dry_runs() {
    reset_qube; echo "INITIAL $(state)"
    run "dry-run prefs" state.single qvm.prefs name=$Q default_dispvm='' test=True
    reset_qube; echo "INITIAL $(state)"
    run "dry-run devices attach" state.single qvm.devices name=$Q "attach=[{\"pci:dom0:$PCI\": []}]" test=True
    reset_qube; echo "INITIAL $(state)"
    run "dry-run prefs pcidevs" state.single qvm.prefs name=$Q "pcidevs=[\"$PCI\"]" test=True
    reset_qube
}

sync_salt() {
    qubesctl saltutil.clear_cache -l quiet --out quiet >/dev/null
    qubesctl saltutil.sync_all refresh=true -l quiet --out quiet >/dev/null
}

swaplog "START: QubesOS/qubes-mgmt-salt-dom0-qvm#43 live run; qubes-mgmt-salt-dom0-qvm 4.3.8-2.rv3testmode (release4.3 plus the fix) installed for one arm, then the signed stock 4.3.8-1 reinstalled; throwaway qube $Q (boot_id $BOOT)"
echo "== rpm -V before: $(rpm -V qubes-mgmt-salt-dom0-qvm; echo exit=$?)" > $LOGS/00-setup.txt
rpm -K $STOCK >> $LOGS/00-setup.txt 2>&1
qvm-create --class AppVM --template fedora-44-xfce --label red \
    --property virt_mode=hvm --property netvm='' $Q >> $LOGS/00-setup.txt 2>&1

# Arm 1: stock
sync_salt
{ header; dry_runs; } > $LOGS/1-stock.txt 2>&1

# Arm 2: patched, plus live-apply regression
swaplog "swap: stock -> qubes-mgmt-salt-dom0-qvm-4.3.8-2.rv3testmode.fc41"
rpm -U $FIXED > $LOGS/2-install.txt 2>&1
sync_salt
{ header; dry_runs
  echo "=== REGRESSION: the same states with test=False must apply ==="
  echo "INITIAL $(state)"
  run "apply prefs" state.single qvm.prefs name=$Q default_dispvm=''
  run "apply devices attach" state.single qvm.devices name=$Q "attach=[{\"pci:dom0:$PCI\": []}]"
  run "apply prefs back to default" state.single qvm.prefs name=$Q default_dispvm='*default*'
  reset_qube
  echo "INITIAL $(state)"
  run "apply prefs pcidevs" state.single qvm.prefs name=$Q "pcidevs=[\"$PCI\"]"
  reset_qube
} > $LOGS/2-patched.txt 2>&1

# Arm 3: reverted (signed stock reinstalled)
swaplog "swap: qubes-mgmt-salt-dom0-qvm-4.3.8-2.rv3testmode.fc41 -> signed stock 4.3.8-1.fc41"
rpm -U --oldpackage $STOCK > $LOGS/3-reinstall.txt 2>&1
sync_salt
{ header; dry_runs; } > $LOGS/3-reverted.txt 2>&1

# Cleanup
reset_qube
qvm-remove -f $Q > $LOGS/9-cleanup.txt 2>&1
{ echo "rpm -q: $(rpm -q qubes-mgmt-salt-dom0-qvm)"; rpm -V qubes-mgmt-salt-dom0-qvm; echo "rpm -V exit=$?";
  qvm-ls --raw-list | grep -c "^$Q\$" | sed 's/^/qube left: /'; } >> $LOGS/9-cleanup.txt 2>&1
swaplog "END: stock qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41 reinstalled ($(rpm -V qubes-mgmt-salt-dom0-qvm >/dev/null 2>&1 && echo rpm-V=clean || echo rpm-V=NOT-clean)), throwaway qube $Q removed; LOCK released (boot_id $BOOT)"
echo E2E-DONE
