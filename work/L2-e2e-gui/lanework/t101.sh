#!/bin/bash
# #101 sys-gui-vnc pillar: render on the real dom0 Salt with test password hashes for the first 'qubes' group member
# (the real /etc/shadow is never read: a private mount namespace binds a test file over it), stock 4.3.19 vs PR file
source /root/e2e/L2/lib.sh
L2Q=""
P=/srv/pillar/base/qvm/sys-gui-vnc.sls; VMQ=e2e-l2-gvnc
hdr "qubes-mgmt-salt-dom0-virtual-machines#101 head 400dd3cbb7e2 (cherry-picked onto release4.3 as 5c4306b7)"
rpm -q qubes-mgmt-salt-dom0-virtual-machines salt; echo "first member of group qubes: $(getent group qubes | cut -d: -f4 | cut -d, -f1)"
cp -a $P /root/e2e/L2/sys-gui-vnc.sls.stock; echo "stock $P sha256 $(sha256sum < $P | cut -c1-16)"; echo "PR file sha256 $(sha256sum < $B/pr101.vnc.sls | cut -c1-16)"
U=$(getent group qubes | cut -d: -f4 | cut -d, -f1)
KNOWN=$(openssl passwd -6 -salt l2esalt l2e-test-pw)
mkdir -p /run/l2e-shadow
for c in normal locked2 lockedhash star empty; do
  case $c in normal) h="$KNOWN";; locked2) h='!!';; lockedhash) h="!$KNOWN";; star) h='*';; empty) h='';; esac
  printf 'root:*:20000:0:99999:7:::\n%s:%s:20000:0:99999:7:::\n' "$U" "$h" > /run/l2e-shadow/$c; chmod 600 /run/l2e-shadow/$c
done
echo "test hashes: normal = openssl passwd -6 -salt l2esalt l2e-test-pw = $KNOWN; locked2 = '!!'; lockedhash = '!'+normal; star = '*'; empty = ''"
qubesctl top.enable qvm.sys-gui-vnc pillar=true 2>&1 | tail -2
render(){ unshare -m bash -c "mount --bind /run/l2e-shadow/$1 /etc/shadow; getent shadow $U | cut -d: -f2 | sed 's/^/   getent shadow hash field: /'; echo '   dom0 (qubesctl pillar.get):'; qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash 2>&1 | sed 's/^/     /' | tail -4; echo '   pillar computed for the GUI qube the way qubesctl --targets does (salt-call --local --id=sys-gui-vnc pillar.get):'; salt-call --local --id=sys-gui-vnc --output=yaml pillar.get qvm:sys-gui-vnc-vm:password-hash 2>&1 | sed 's/^/     /' | tail -3"; }
for v in stock pr; do
  echo; echo "######## pillar file: $v"
  [ $v = pr ] && install -m 644 $B/pr101.vnc.sls $P || install -m 644 /root/e2e/L2/sys-gui-vnc.sls.stock $P
  echo "   $P sha256 $(sha256sum < $P | cut -c1-16)"
  for c in normal locked2 lockedhash star empty; do echo "-- case $c"; render $c; done
done
echo; echo "######## restore"
install -m 644 /root/e2e/L2/sys-gui-vnc.sls.stock $P; qubesctl top.disable qvm.sys-gui-vnc pillar=true 2>&1 | tail -1
rpm -V qubes-mgmt-salt-dom0-virtual-machines && echo "rpm -V clean"; ls /srv/pillar/_tops/base/; rm -rf /run/l2e-shadow
