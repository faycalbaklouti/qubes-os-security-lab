#!/bin/bash
# #101 follow-up: pillar for the GUI qube computed with the exact command qubessalt uses (qubesctl --dom0-only --id=<vm> pillar.items)
source /root/e2e/L2/lib.sh
P=/srv/pillar/base/qvm/sys-gui-vnc.sls
hdr "qubes-mgmt-salt-dom0-virtual-machines#101 follow-up: GUI-qube pillar via qubesctl --dom0-only --id"
U=$(getent group qubes | cut -d: -f4 | cut -d, -f1); KNOWN=$(openssl passwd -6 -salt l2esalt l2e-test-pw)
mkdir -p /run/l2e-shadow; printf 'root:*:20000:0:99999:7:::\n%s:%s:20000:0:99999:7:::\n' "$U" "$KNOWN" > /run/l2e-shadow/normal; printf 'root:*:20000:0:99999:7:::\n%s::20000:0:99999:7:::\n' "$U" > /run/l2e-shadow/empty; chmod 600 /run/l2e-shadow/*
cp -a $P /root/e2e/L2/sys-gui-vnc.sls.stock2
qubesctl top.enable qvm.sys-gui-vnc pillar=true >/dev/null 2>&1; echo "pillar tops: $(ls /srv/pillar/_tops/base/ | tr '\n' ' ')"
for v in stock pr; do
  [ $v = pr ] && install -m 644 $B/pr101.vnc.sls $P
  echo "######## $v file (sha256 $(sha256sum < $P | cut -c1-16))"
  for c in normal empty; do
    echo "-- case $c"
    unshare -m bash -c "mount --bind /run/l2e-shadow/$c /etc/shadow; for id in dom0 sys-gui-vnc; do echo \"   qubesctl --dom0-only --id=\$id --output=yaml pillar.items -> qvm:sys-gui-vnc-vm:\"; qubesctl --dom0-only --id=\$id --output=yaml pillar.items 2>&1 | sed 's/\x1b\[[0-9;]*m//g' | grep -A2 'sys-gui-vnc-vm' | sed 's/^/     /' | head -3; done"
  done
done
cp -a /root/e2e/L2/sys-gui-vnc.sls.stock2 $P; qubesctl top.disable qvm.sys-gui-vnc pillar=true >/dev/null 2>&1; echo "pillar tops after: $(ls /srv/pillar/_tops/base/ | tr '\n' ' ')"; rpm -V qubes-mgmt-salt-dom0-virtual-machines && echo "rpm -V clean"; rm -rf /run/l2e-shadow
