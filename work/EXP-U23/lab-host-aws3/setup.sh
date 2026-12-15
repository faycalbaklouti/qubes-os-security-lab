#!/bin/bash
# EXP-U23 lab setup, run as root in the u23 lab dom0 (private nested Qubes OS 4.3.2 lab on aws3, KSM on at L0).
# Uses the shipped Salt states for sys-audio and sys-gui (sys-gui with the documented 'ro' pillar option),
# then creates throwaway test qubes and plants secret markers on the qubes that must stay out of scope.
D=/root/completion-20261212/EXP-U23
mkdir -p $D
exec > >(tee -a $D/setup.log) 2>&1
echo "=== setup start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-mgmt-salt-dom0-virtual-machines qubes-core-admin-client salt

echo "=== shipped state qvm.sys-audio"
qubesctl state.sls qvm.sys-audio 2>&1 | tail -25
echo "=== shipped state qvm.default-audiovm"
qubesctl state.sls qvm.default-audiovm 2>&1 | tail -12
echo "=== shipped state qvm.sys-gui (pillar admin-global-permissions=ro, documented option; no dummy modules)"
qubesctl state.sls qvm.sys-gui pillar='{"qvm": {"sys-gui": {"admin-global-permissions": "ro", "dummy-modules": []}}}' 2>&1 | tail -40
echo "=== shipped state qvm.default-guivm"
qubesctl state.sls qvm.default-guivm 2>&1 | tail -12

echo "=== policy written by the states"
ls -la /etc/qubes/policy.d/ /etc/qubes/policy.d/include/
for f in /etc/qubes/policy.d/include/admin-*; do echo "== $f"; grep -v '^#' "$f" | grep -v '^$'; done
echo "== 50-sys-audio.policy"; cat /etc/qubes/policy.d/50-sys-audio.policy
echo "== 50-gui-sys-gui.policy"; cat /etc/qubes/policy.d/50-gui-sys-gui.policy

echo "=== test qubes"
for n in e2e-u23-in1 e2e-u23-in2; do qvm-create -C AppVM -t fedora-44-xfce -l red "$n"; done
qvm-create -C AppVM -t fedora-44-xfce -l orange e2e-u23-dvm && qvm-prefs e2e-u23-dvm template_for_dispvms True
qvm-create -C AppVM -t fedora-44-xfce -l black e2e-u23-out1
qvm-prefs e2e-u23-out1 guivm dom0
qvm-prefs e2e-u23-out1 audiovm dom0
qvm-prefs vault guivm dom0
qvm-prefs vault audiovm dom0
# stand-in for the paranoid-restore disposable (85-admin-backup-restore.policy) and a qube being restored
qvm-create -C AppVM -t fedora-44-xfce -l gray e2e-u23-rmgmt && qvm-tags e2e-u23-rmgmt add backup-restore-mgmt
qvm-create -C AppVM -t fedora-44-xfce -l gray e2e-u23-rip && qvm-tags e2e-u23-rip add backup-restore-in-progress

echo "=== secret markers on out-of-scope qubes"
SEC=$(python3 -c 'import secrets; print(secrets.token_hex(6))')
echo "$SEC" > $D/secret.txt
for v in e2e-u23-out1 vault; do
  qvm-features "$v" u23-secret "${v}SECRET$SEC"
  qvm-tags "$v" add "u23sec-$SEC"
  qvm-prefs "$v" kernelopts "u23kopt=${v}KOPT$SEC"
  qvm-firewall "$v" add accept "dsthost=${v}fw$SEC.example"
  qvm-notes "$v" --set "${v}NOTE$SEC"
done
qvm-features dom0 u23-dom0-marker "DOM0FEATURE$SEC"

echo "=== resulting state"
qubes-prefs default_guivm; qubes-prefs default_audiovm
qvm-ls --raw-data -O NAME,CLASS,STATE,GUIVM,AUDIOVM,TAGS | column -t -s'|'
echo "=== setup end $(date -u +%FT%TZ)"
