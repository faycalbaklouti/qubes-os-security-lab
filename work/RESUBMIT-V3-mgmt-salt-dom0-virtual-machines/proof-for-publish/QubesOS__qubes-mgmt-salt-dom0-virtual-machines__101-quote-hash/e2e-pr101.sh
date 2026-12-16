#!/bin/bash
# qubes-mgmt-salt-dom0-virtual-machines#101: dom0 Salt with the sys-gui-vnc and sys-gui-gpu pillar tops
# enabled, for five password fields of the first user in the qubes group. Arms: the signed stock RPM,
# the RPM built from the PR branch, the RPM built from its base (the fix reverted), then the stock RPM again.
# The real /etc/shadow is never read: each case binds a test file over it in a private mount namespace.
set -u
D=/root/e2e/RV3-mgmt101
LANE=RESUBMIT-V3-mgmt-salt-dom0-virtual-machines
STOCK=/root/e2e/L2/stock/qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fc41.noarch.rpm
PR=$D/qubes-mgmt-salt-dom0-virtual-machines-4.4.0-1.rv3pr101.fc41.noarch.rpm
BASE=$D/qubes-mgmt-salt-dom0-virtual-machines-4.4.0-1.rv3base.fc41.noarch.rpm
ts(){ date -u +%FT%TZ; }
boot=$(cat /proc/sys/kernel/random/boot_id)
echo "== $(ts) host $(hostname) boot_id $boot $(cat /etc/qubes-release) kernel $(uname -r) KSM run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-mgmt-salt-dom0-virtual-machines salt qubes-mgmt-salt-dom0
sha256sum "$STOCK" "$PR" "$BASE"
U=$(getent group qubes | cut -d: -f4 | cut -d, -f1)
echo "first member of group qubes: $U"
HASH=$(openssl passwd -6 -salt rv3salt rv3-test-pw)
S=/run/rv3-mgmt101-shadow; mkdir -p $S
for c in normal locked2 lockedhash star empty; do
  case $c in normal) h="$HASH";; locked2) h='!!';; lockedhash) h="!$HASH";; star) h='*';; empty) h='';; esac
  printf 'root:*:20000:0:99999:7:::\n%s:%s:20000:0:99999:7:::\n' "$U" "$h" > $S/$c; chmod 600 $S/$c
done
echo "test fields: normal = openssl passwd -6 -salt rv3salt rv3-test-pw; locked2 = !!; lockedhash = ! + normal; star = *; empty = ''"
echo "harmless state used for the state run (test=True): qvm.default-guivm"; cat /srv/formulas/base/virtual-machines-formula/qvm/default-guivm.sls

echo "$(ts) $LANE START: dom0 package qubes-mgmt-salt-dom0-virtual-machines swapped (PR and base RPMs, unsigned local builds), pillar tops qvm.sys-gui-vnc and qvm.sys-gui-gpu enabled for the run; stock 4.3.19 restored after (boot_id $boot, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
echo "pillar tops before: $(ls /srv/pillar/_tops/base/ | tr '\n' ' ')"
qubesctl top.enable qvm.sys-gui-vnc pillar=true >/dev/null 2>&1
qubesctl top.enable qvm.sys-gui-gpu pillar=true >/dev/null 2>&1
echo "pillar tops for the run: $(ls /srv/pillar/_tops/base/ | tr '\n' ' ')"

run_case(){
  unshare -m bash -c "
    mount --bind $S/$1 /etc/shadow
    echo \"   password field: \$(getent shadow $U | cut -d: -f2)\"
    for vm in sys-gui-vnc sys-gui-gpu; do
      echo \"   \$ qubesctl pillar.get qvm:\$vm-vm:password-hash\"
      qubesctl pillar.get qvm:\$vm-vm:password-hash 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | grep -v '^ *raise\|^Traceback\|^  File' | tail -3 | sed 's/^/     /'
    done
    echo '   \$ qubesctl state.sls qvm.default-guivm test=True'
    qubesctl state.sls qvm.default-guivm test=True > /tmp/rv3-state.out 2>&1; rc=\$?
    sed 's/\x1b\[[0-9;]*m//g' /tmp/rv3-state.out | grep -E 'Pillar failed|Rendering SLS|Succeeded|Failed:|Result:|Comment:' | head -5 | sed 's/^/     /'
    echo \"     exit status \$rc\"; rm -f /tmp/rv3-state.out
  "
}
arm(){
  echo; echo "######## arm: $1"
  if [ "$2" != installed ]; then rpm -U --oldpackage --nosignature --replacepkgs "$2" 2>&1 | tail -2; fi
  rpm -q qubes-mgmt-salt-dom0-virtual-machines
  for f in sys-gui-vnc sys-gui-gpu; do echo "   /srv/pillar/base/qvm/$f.sls: $(grep 'password-hash:' /srv/pillar/base/qvm/$f.sls | sed 's/^ *//')"; done
  for c in normal locked2 lockedhash star empty; do echo "-- case $c"; run_case $c; done
}
arm "stock 4.3.19 (signed, as installed)" installed
arm "PR branch build 00c910a5" "$PR"
arm "base build e0836d54 (fix reverted)" "$BASE"

echo; echo "######## restore"
rpm -U --oldpackage "$STOCK" 2>&1 | tail -2
rpm -q qubes-mgmt-salt-dom0-virtual-machines
rpm -V qubes-mgmt-salt-dom0-virtual-machines && echo "rpm -V clean"
rpm -K "$STOCK" | sed 's/^/   /'
qubesctl top.disable qvm.sys-gui-vnc pillar=true >/dev/null 2>&1
qubesctl top.disable qvm.sys-gui-gpu pillar=true >/dev/null 2>&1
echo "pillar tops after: $(ls /srv/pillar/_tops/base/ | tr '\n' ' ')"
rm -rf $S
echo "$(ts) $LANE END: stock qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1 reinstalled, rpm -V clean, pillar tops back to qvm.top only (boot_id $boot)" >> /root/e2e/SWAP.log
echo "== $(ts) done"
