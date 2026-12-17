#!/bin/bash
set -u
D=/root/e2e/oqu
cd "$D" || exit 1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
T=qubes.tests.integ.dispvm
H=/usr/lib/python3.13/site-packages/qubes/tests/__init__.py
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
harness_fix() {
    sed -i 's/"whonix" in self\.app\.default_netvm\.name:/"whonix" in getattr(self.app.default_netvm, "name", ""):/' "$H"
    say "harness line: $(grep -n '"whonix" in ' "$H" | head -1)"
    rm -rf /usr/lib/python3.13/site-packages/qubes/tests/__pycache__/__init__.*
}
itest() {
    local tag=$1; shift
    say "itest $tag: $*"
    systemctl stop qubesd
    mkdir -p "$D/itest-$tag"
    (cd "$D/itest-$tag" && timeout 3600 python3 -m qubes.tests.run -v "$@") > "$D/s7.$tag.log" 2>&1
    say "itest $tag rc=$?"
    grep -E "^(Ran|OK|FAILED)" "$D/s7.$tag.log"
    systemctl start qubesd
    wait_qubesd && say "qubesd back"
    left=$(qvm-ls --raw-list | grep '^test-inst-' | tr '\n' ' ')
    if [ -n "$left" ]; then
        say "WARNING: test-inst qubes left: $left"
        for q in $left; do qvm-kill "$q" 2>/dev/null; qvm-remove -f "$q" 2>/dev/null; done
    fi
    say "untracked domains: $(comm -23 <(xl list | awk 'NR>1{print $1}' | grep -v -e '^Domain-0$' -e '-dm$' | sort) <(qvm-ls --raw-list | sort) | tr '\n' ' ')"
}

swaplog "START (third pass): qubes-core-dom0 swaps (signed 4.3.53 -> signed 4.3.55 -> patch build C2 -> signed 4.3.53); one-line change to the installed test harness ($H, default_netvm None) after each install, undone by the reinstall; qubesd stopped during integration tests"
rpm -q qubes-core-dom0 > pkg-before3.txt
rpm -V qubes-core-dom0 > rpmV-before3.txt 2>&1

install_pkg rpms/signed-qubes-core-dom0-4.3.55-1.fc41.noarch.rpm && harness_fix && {
    itest B0y-tc21 "$T/TC_21_DispVM_Preload"
}

install_pkg rpms/C/qubes-core-dom0-*.rpm && harness_fix && {
    itest Cy-tc21 "$T/TC_21_DispVM_Preload"
    itest Cy-tc10-tc04 "$T/TC_10_DispVM_Misc" "$T/TC_04_DispVM"
    itest Cy-tc20 "$T/TC_20_DispVM_fedora-44-xfce"
}

install_pkg rpms/signed-qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
rpm -V qubes-core-dom0 > rpmV-after3.txt 2>&1
rpm -q qubes-core-dom0 > pkg-after3.txt
if diff -q rpmV-before3.txt rpmV-after3.txt >/dev/null && diff -q pkg-before3.txt pkg-after3.txt >/dev/null; then
    swaplog "END (third pass): $(cat pkg-after3.txt) restored, rpm -V same as before, test harness file restored by the reinstall, $(qvm-ls --raw-list | grep -c -E '^(test-inst|e2e-oqu)') test qubes left"
else
    swaplog "END (third pass) WITH DIFFERENCES: see $D/rpmV-before3.txt and rpmV-after3.txt"
fi
say "session3 done"
