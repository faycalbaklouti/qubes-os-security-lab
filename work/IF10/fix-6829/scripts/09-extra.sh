#!/bin/bash
# IF10 / qubes-issues#6829: global default_netvm change and same-value netvm set, with the emulated-NIC HVM on the default netvm
TAG=${1:?tag}
D=/root/completion-20261212/IF10
L=$D/extra-$TAG; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
HVM=e2e-if10-hvm
ts() { date -u +%H:%M:%S; }
echo "== extra-$TAG start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0
ORIG_DEFAULT=$(qubes-prefs default_netvm)
qvm-shutdown --wait --timeout 120 $HVM 2>/dev/null
qvm-prefs --default $HVM netvm
echo "default_netvm=$ORIG_DEFAULT; qvm-prefs line for netvm (D = default value): $(qvm-prefs $HVM | grep '^netvm ')"
qvm-start $HVM && echo "  $(ts) $HVM started"
echo "  stubdom vif: $(xl network-list $HVM-dm | awk 'NR>1{printf "backend-domid=%s state=%s", $2, $5}')  ($ORIG_DEFAULT is domid $(xl domid $ORIG_DEFAULT))"
echo "### $(ts) qvm-prefs $HVM netvm $ORIG_DEFAULT   (the netvm it already uses, set explicitly)"
qvm-prefs $HVM netvm $ORIG_DEFAULT; echo "    exit code $?"
qvm-prefs --default $HVM netvm; echo "    reset to default: exit code $?"
echo "### $(ts) qubes-prefs default_netvm e2e-if10-fwb   ($HVM runs with the default netvm)"
qubes-prefs default_netvm e2e-if10-fwb; echo "    exit code $?"
echo "    default_netvm now: $(qubes-prefs default_netvm); $HVM netvm: $(qvm-prefs $HVM netvm)"
echo "    stubdom vif: $(xl network-list $HVM-dm | awk 'NR>1{printf "backend-domid=%s state=%s", $2, $5}'); guest vif: $(xl network-list $HVM | awk 'NR>1{printf "backend-domid=%s state=%s", $2, $5}')"
qvm-shutdown --wait --timeout 120 $HVM
[ "$(qubes-prefs default_netvm)" = "$ORIG_DEFAULT" ] || qubes-prefs default_netvm "$ORIG_DEFAULT"; echo "    cleanup: $HVM halted, default_netvm is $(qubes-prefs default_netvm)"
qvm-prefs $HVM netvm e2e-if10-fwa
echo "== extra-$TAG end $(date -u +%FT%TZ)"
