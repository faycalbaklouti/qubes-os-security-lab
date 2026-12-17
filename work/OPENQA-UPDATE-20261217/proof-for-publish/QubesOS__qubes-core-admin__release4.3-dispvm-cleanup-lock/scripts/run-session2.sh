#!/bin/bash
# usage: run-session2.sh   (dom0 of the test machine, as root; holds /root/e2e/LOCK for the whole run)
set -u
D=/root/e2e/oqu
cd "$D" || exit 1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
exec 9>/root/e2e/LOCK
flock 9
swaplog() { echo "$(date -u +%FT%TZ) OPENQA-UPDATE-20261217 $* (boot_id $BOOT)" >> /root/e2e/SWAP.log; }
wait_qubesd() { for _ in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 1; done; return 1; }
install_pkg() {
    echo "[$(date -u +%FT%TZ)] installing $1"
    rpm -U --oldpackage --replacepkgs "$1" || return 1
    systemctl daemon-reload
    systemctl restart qubesd
    wait_qubesd
    rpm -q qubes-core-dom0
}
T=qubes.tests.integ

swaplog "START (second pass): qubes-core-dom0 swaps (signed 4.3.53 -> signed 4.3.55 -> two branch builds -> signed 4.3.53), throwaway qubes e2e-oqu-*, qubesd stopped during integration tests"
rpm -q qubes-core-dom0 > pkg-before2.txt
rpm -V qubes-core-dom0 > rpmV-before2.txt 2>&1

bash e2e-oqu2.sh setup2 setup

install_pkg rpms/signed-qubes-core-dom0-4.3.55-1.fc41.noarch.rpm && {
    bash e2e-oqu2.sh B0v2 s1 s2 s3 s4 s5 s6
    ITESTS="$T.dispvm/TC_21_DispVM_Preload/test_016_preload_race_less $T.dispvm/TC_21_DispVM_Preload/test_017_preload_autostart" \
        bash e2e-oqu2.sh B0v2 s7
}

install_pkg rpms/B1t/qubes-core-dom0-*.rpm && bash e2e-oqu2.sh B1tv2 s2 s3

install_pkg rpms/C/qubes-core-dom0-*.rpm && {
    bash e2e-oqu2.sh C s1 s2 s3 s4 s5 s6
    ITESTS="$T.dispvm/TC_04_DispVM $T.dispvm/TC_10_DispVM_Misc $T.dispvm/TC_21_DispVM_Preload $T.dispvm/TC_20_DispVM_fedora-44-xfce" \
        bash e2e-oqu2.sh C s7
}

install_pkg rpms/signed-qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
bash e2e-oqu2.sh teardown2 teardown
rpm -V qubes-core-dom0 > rpmV-after2.txt 2>&1
rpm -q qubes-core-dom0 > pkg-after2.txt
if diff -q rpmV-before2.txt rpmV-after2.txt >/dev/null && diff -q pkg-before2.txt pkg-after2.txt >/dev/null; then
    swaplog "END (second pass): $(cat pkg-after2.txt) restored, rpm -V same as before, e2e-oqu-* qubes removed ($(qvm-ls --raw-list | grep -c e2e-oqu) left)"
else
    swaplog "END (second pass) WITH DIFFERENCES: see $D/rpmV-before2.txt and rpmV-after2.txt"
fi
echo "[$(date -u +%FT%TZ)] session2 done"
