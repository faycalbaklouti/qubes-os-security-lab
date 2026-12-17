#!/bin/bash
# usage: run-session.sh   (dom0 of the test machine, as root; holds /root/e2e/LOCK for the whole run)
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

swaplog "START: qubes-core-dom0 swaps (signed 4.3.53 -> signed 4.3.55 -> two branch builds -> signed 4.3.53), throwaway qubes e2e-oqu-*, qubesd stopped during integration tests"
rpm -q qubes-core-dom0 > pkg-before.txt
rpm -V qubes-core-dom0 > rpmV-before.txt 2>&1

bash e2e-oqu.sh setup setup

install_pkg rpms/signed-qubes-core-dom0-4.3.55-1.fc41.noarch.rpm && {
    bash e2e-oqu.sh B0 s1 s2 s3 s4 s5 s6
    ITESTS="qubes.tests.integ.dispvm.TC_21_DispVM_Preload.test_016_preload_race_less qubes.tests.integ.dispvm.TC_21_DispVM_Preload.test_017_preload_autostart" \
        bash e2e-oqu.sh B0 s7
}

install_pkg rpms/B1t/qubes-core-dom0-*.rpm && {
    bash e2e-oqu.sh B1t s1 s2
    ITESTS="qubes.tests.integ.dispvm.TC_10_DispVM_Misc" bash e2e-oqu.sh B1t s7
}

install_pkg rpms/B2/qubes-core-dom0-*.rpm && {
    bash e2e-oqu.sh B2 s1 s2 s3 s4 s5 s6
    ITESTS="qubes.tests.integ.dispvm.TC_04_DispVM qubes.tests.integ.dispvm.TC_10_DispVM_Misc qubes.tests.integ.dispvm.TC_21_DispVM_Preload qubes.tests.integ.basic.TC_00_Basic.test_200_shutdown_event_race qubes.tests.integ.basic.TC_00_Basic.test_201_shutdown_event_race qubes.tests.integ.basic.TC_00_Basic.test_207_domain_start_prohibition qubes.tests.integ.basic.TC_00_Basic.test_208_domain_start_cancellation" \
        bash e2e-oqu.sh B2 s7
}

install_pkg rpms/signed-qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
bash e2e-oqu.sh teardown teardown
rpm -V qubes-core-dom0 > rpmV-after.txt 2>&1
rpm -q qubes-core-dom0 > pkg-after.txt
if diff -q rpmV-before.txt rpmV-after.txt >/dev/null && diff -q pkg-before.txt pkg-after.txt >/dev/null; then
    swaplog "END: $(cat pkg-after.txt) restored, rpm -V same as before, e2e-oqu-* qubes removed ($(qvm-ls --raw-list | grep -c e2e-oqu) left)"
else
    swaplog "END WITH DIFFERENCES: see $D/rpmV-before.txt and rpmV-after.txt"
fi
echo "[$(date -u +%FT%TZ)] session done"
