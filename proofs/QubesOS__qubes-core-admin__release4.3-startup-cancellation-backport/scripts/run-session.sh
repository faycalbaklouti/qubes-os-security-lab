#!/bin/bash
# usage: run-session.sh <arm>=<rpm>...   (dom0 of a test machine, as root); runs every scenario per arm under /root/e2e/LOCK, then puts the installed package back
set -u
LANE=REV-1045-BEN-20261218
D=/root/e2e/$LANE
cd "$D" || exit 1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
exec 9>/root/e2e/LOCK
flock 9
swaplog() { echo "$(date -u +%FT%TZ) $LANE $* (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null))" >> /root/e2e/SWAP.log; }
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
others() { qvm-ls --running --raw-list | grep -v -e '^dom0$' -e '^e2e-rbk' | tr '\n' ' '; }
ORIG=$(rpm -q qubes-core-dom0)
rpm -V qubes-core-dom0 > rpmV-before.txt 2>&1
swaplog "START: qubes-core-dom0 swaps ($ORIG -> $(echo "$@" | sed 's/=[^ ]*//g') -> $ORIG), qubesd restarted at each swap, throwaway qubes e2e-rbk-*, no qubesd stop; other running qubes: $(others); load: $(cut -d' ' -f1-3 /proc/loadavg)"
for a in "$@"; do
    arm=${a%%=*}; pkg=${a#*=}
    if install_pkg "$pkg"; then
        say "arm $arm: load $(cut -d' ' -f1-3 /proc/loadavg), other running qubes: $(others)"
        bash "$D/e2e-rbk.sh" "$arm" setup s1 s2 s3 s4 s5 s6 teardown setup8 s8 teardown8
    else
        say "arm $arm: install failed, skipped"
    fi
done
install_pkg "$D/rpms/signed-$ORIG.rpm"
rpm -V qubes-core-dom0 > rpmV-after.txt 2>&1
if [ "$(rpm -q qubes-core-dom0)" = "$ORIG" ] && diff -q rpmV-before.txt rpmV-after.txt >/dev/null; then
    swaplog "END: $ORIG restored, rpm -V same as before, test qubes left: $(qvm-ls --raw-list | grep -c '^e2e-rbk'), untracked domains: $(comm -23 <(xl list | awk 'NR>1{print $1}' | grep -v -e '^Domain-0$' -e '-dm$' | sort) <(qvm-ls --raw-list | sort) | tr '\n' ' ')"
else
    swaplog "END WITH DIFFERENCES: see $D/rpmV-before.txt and rpmV-after.txt"
fi
say "session done"
