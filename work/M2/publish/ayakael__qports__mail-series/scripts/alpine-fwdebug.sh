#!/bin/bash
# Why does qubes-iptables fail on the patched Alpine template?  alpine-fwdebug.sh <rpm> <apk-dir>
set -uo pipefail
D=/root/e2e/M; TPL=alpine325; FW=e2e-m-dfw; NET=e2e-m-dnet
qd() { local i; for i in $(seq 120); do systemctl -q is-active qubesd && qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 5; done; }
vroot() { local vm=$1; shift; echo "[$vm]# $*"; qvm-run -q -p -u root --no-gui "$vm" "$*" 2>&1; }
PX='export http_proxy=http://127.0.0.1:8082/ https_proxy=http://127.0.0.1:8082/;'
qvm-check -q $TPL 2>/dev/null && { echo "ABORT: $TPL exists"; exit 3; }
for try in $(seq 40); do qd; qvm-template install --nogpgcheck "$1" > /tmp/m-dbg.out 2>&1; cat /tmp/m-dbg.out; grep -q "Cannot get lock" /tmp/m-dbg.out || break; sleep 30; done
qd; qvm-check -q $TPL || { echo "ABORT: not installed"; exit 4; }
vroot $TPL "sed -i 's#^http://[^ ]*/v3.25/qubes-r4.3#https://ayakael.net/api/packages/forge/alpine/v3.25/qubes-r4.3#' /etc/apk/repositories"
qvm-run -q -p -u root $TPL 'cat > "/etc/apk/keys/forge@b2ff21766c631a31bce7e92ff4d13ce0f6e2e106ed9595a4c4b7d42a597c2aad.rsa.pub"' < "$D/forge@b2ff21766c631a31bce7e92ff4d13ce0f6e2e106ed9595a4c4b7d42a597c2aad.rsa.pub"
for f in "$2"/*.rsa.pub "$2"/qubes-vm-networking-*.apk; do qvm-run -q -p -u root $TPL "cat > /root/$(basename "$f")" < "$f"; done
vroot $TPL "cp /root/*.rsa.pub /etc/apk/keys/; $PX apk update >/dev/null 2>&1; apk add /root/qubes-vm-networking-*.apk 2>&1 | tail -n 2"
qd; qvm-shutdown -q --wait $TPL
qd; qvm-create -q --class AppVM --template $TPL --label orange --prop provides_network=True --prop netvm=$NET $FW
qd; qvm-start -q $FW; sleep 5
vroot $FW 'cat /var/log/qubes/qubes-iptables.log 2>&1 | tail -n 20; ls -la /usr/lib/qubes/init/qubes-iptables /etc/qubes/*.nft; head -60 /usr/lib/qubes/init/qubes-iptables'
vroot $FW '/usr/lib/qubes/init/qubes-iptables start; echo "qubes-iptables start rc=$?"; for f in /etc/qubes/qubes-ipv4.nft /etc/qubes/qubes-ipv6.nft /etc/qubes/qubes-ipv6-disabled.nft /etc/qubes/qubes-antispoof.nft; do [ -f $f ] && { nft -c -f $f; echo "nft -c $f rc=$?"; }; done; nft list tables; command -v nft; ls -la /sbin/nft /usr/sbin/nft 2>&1'
qd; qvm-shutdown -q --wait $FW; qvm-remove -q -f $FW
qd; yes | qvm-template remove $TPL 2>&1 | tail -n 1
qvm-ls --raw-list | grep -E "e2e-m|alpine"
