#!/bin/bash
set -u
D=/root/e2e/oqu
cd "$D" || exit 1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
exec 9>/root/e2e/LOCK
flock 9
swaplog() { echo "$(date -u +%FT%TZ) OPENQA-UPDATE-20261217 $* (boot_id $BOOT)" >> /root/e2e/SWAP.log; }
say() { echo "[$(date -u +%FT%T.%3NZ)] $*"; }
wait_qubesd() { for _ in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
install_pkg() {
    say "installing $1"
    rpm -U --oldpackage --replacepkgs "$1" || return 1
    systemctl daemon-reload
    systemctl restart qubesd
    wait_qubesd
    rpm -q qubes-core-dom0
}

swaplog "START (fourth pass): qubes-core-dom0 swaps (signed 4.3.53 -> signed 4.3.55 -> patch build C2 -> signed 4.3.53), throwaway qubes e2e-oqu-net8 and e2e-oqu-dvm8, preloads dropped while their net qube starts"
rpm -q qubes-core-dom0 > pkg-before4.txt
rpm -V qubes-core-dom0 > rpmV-before4.txt 2>&1

install_pkg rpms/signed-qubes-core-dom0-4.3.55-1.fc41.noarch.rpm && {
    bash e2e-oqu3.sh setup8 setup8
    bash e2e-oqu3.sh B0z s8
}

install_pkg rpms/C/qubes-core-dom0-*.rpm && bash e2e-oqu3.sh Cz s8

install_pkg rpms/signed-qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
bash e2e-oqu3.sh teardown8 teardown8
rpm -V qubes-core-dom0 > rpmV-after4.txt 2>&1
rpm -q qubes-core-dom0 > pkg-after4.txt
if diff -q rpmV-before4.txt rpmV-after4.txt >/dev/null && diff -q pkg-before4.txt pkg-after4.txt >/dev/null; then
    swaplog "END (fourth pass): $(cat pkg-after4.txt) restored, rpm -V same as before, $(qvm-ls --raw-list | grep -c e2e-oqu) e2e-oqu qubes left"
else
    swaplog "END (fourth pass) WITH DIFFERENCES: see $D/rpmV-before4.txt and rpmV-after4.txt"
fi
say "session4 done"
