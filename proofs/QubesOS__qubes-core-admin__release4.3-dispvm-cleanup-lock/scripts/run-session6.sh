#!/bin/bash
# Session 6 (dom0 of bare-metal host, as root, under /root/e2e/LOCK):
# the openQA case TC_21 test_016_preload_race_less with the test process under
# a CPU limit (systemd scope CPUQuota) so a start is as slow as in openQA,
# before (signed 4.3.55) and after (patch build C2), then the job's other
# classes without the limit; signed 4.3.53 is put back at the end.
set -u
D=/root/e2e/oqu
cd "$D" || exit 1
BOOT=$(cat /proc/sys/kernel/random/boot_id)
T=qubes.tests.integ.dispvm
T16=$T/TC_21_DispVM_Preload/test_016_preload_race_less
H=/usr/lib/python3.13/site-packages/qubes/tests/__init__.py
VG=qubes_dom0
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
    say "now $(rpm -q qubes-core-dom0)"
}
harness_fix() {
    sed -i 's/"whonix" in self\.app\.default_netvm\.name:/"whonix" in getattr(self.app.default_netvm, "name", ""):/' "$H"
    say "harness line: $(grep -n '"whonix" in ' "$H" | head -1)"
    rm -rf /usr/lib/python3.13/site-packages/qubes/tests/__pycache__/__init__.*
}
untracked() {
    comm -23 <(xl list | awk 'NR>1{print $1}' | grep -v -e '^Domain-0$' -e '-dm$' -e '^(null)$' | sort) \
        <(qvm-ls --raw-list | sort)
}
reap() {
    local n lv pid
    for n in $(untracked); do
        say "reap: destroying untracked domain $n"
        xl destroy "$n"
    done
    for n in $(lvs --noheadings -o lv_name "$VG" | tr -d ' ' | sed -n 's/^vm-\(disp[0-9]*\)-.*/\1/p' | sort -u); do
        qvm-ls --raw-list | grep -qx "$n" && continue
        for lv in $(lvs --noheadings -o lv_name "$VG" | tr -d ' ' | grep "^vm-$n-"); do
            say "reap: removing $VG/$lv"
            lvremove -f "$VG/$lv" >/dev/null
        done
    done
    for n in $(virsh -c xen:/// list --all --name 2>/dev/null | grep -E '^(disp[0-9]+|test-inst-)'); do
        qvm-ls --raw-list | grep -qx "$n" && continue
        say "reap: undefining libvirt domain $n"
        virsh -c xen:/// undefine "$n" >/dev/null 2>&1
    done
    for n in $(ls /var/lib/qubes/appvms | grep -E '^disp[0-9]+$'); do
        qvm-ls --raw-list | grep -qx "$n" || { say "reap: removing /var/lib/qubes/appvms/$n"; rm -rf "/var/lib/qubes/appvms/$n"; }
    done
    for pid in $(pgrep -f '^/usr/sbin/qubesdb-daemon [0-9]+ (disp[0-9]+|test-inst-)') $(pgrep -f 'qrexec-daemon .* (disp[0-9]+|test-inst-)'); do
        n=$(tr '\0' '\n' < /proc/$pid/cmdline | grep -E -m1 '^(disp[0-9]+|test-inst-.*)$')
        [ -n "$n" ] || continue
        qvm-ls --raw-list | grep -qx "$n" && continue
        say "reap: stopping $(tr '\0' ' ' < /proc/$pid/cmdline)"
        kill "$pid" 2>/dev/null
    done
}
# itest <tag> <cpu quota percent, or 0 for none> <timeout s> <tests...>
itest() {
    local tag=$1 q=$2 tmo=$3; shift 3
    local wrap=()
    [ "$q" != 0 ] && wrap=(systemd-run --scope --quiet -p "CPUQuota=${q}%" --)
    say "itest $tag (CPUQuota ${q}%): $*"
    systemctl stop qubesd
    mkdir -p "$D/itest6-$tag"
    (cd "$D/itest6-$tag" && DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 "${wrap[@]}" \
        timeout -s INT -k 60 "$tmo" python3 -m qubes.tests.run -v \
        --logfile "e2e/oqu/itest6-$tag/qubes-tests.log" "$@") > "$D/s6.$tag.log" 2>&1
    say "itest $tag rc=$?"
    grep -E "^(Ran|OK|FAILED)" "$D/s6.$tag.log"
    systemctl start qubesd
    wait_qubesd && say "qubesd back"
    say "untracked domains after $tag: $(untracked | tr '\n' ' ')"
    left=$(qvm-ls --raw-list | grep '^test-inst-' | tr '\n' ' ')
    if [ -n "$left" ]; then
        say "WARNING: test-inst qubes left: $left"
        for q in $left; do qvm-kill "$q" 2>/dev/null; qvm-remove -f "$q" 2>/dev/null; done
    fi
    reap
}
raced() {
    # the openQA failure: cleanup() of a starting preload, then its volumes in use
    grep -q "Domain is powered off" "$D/itest6-$1/qubes-tests.log" "$D/s6.$1.log" 2>/dev/null &&
        grep -q -E "Logical volume qubes_dom0/vm-disp[0-9]+-[a-z-]+ in use" "$D/itest6-$1/qubes-tests.log" "$D/s6.$1.log" 2>/dev/null
}
verdict() {
    local tag=$1
    say "verdict $tag: result=$(grep -E '^(OK|FAILED)' "$D/s6.$tag.log" | tail -1) race=$(raced "$tag" && echo yes || echo no)"
}

swaplog "START (session 6): qubes-core-dom0 swaps (signed 4.3.53 -> signed 4.3.55 -> patch build C2 -> signed 4.3.53), same one-line harness change as before, test process under a systemd CPUQuota for the test_016 and TC_21 runs, qubesd stopped during the tests, throwaway test-inst-* qubes only"
rpm -q qubes-core-dom0 > pkg-before6.txt
rpm -V qubes-core-dom0 > rpmV-before6.txt 2>&1
say "before: $(cat pkg-before6.txt), KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a), $(xl info | grep -E '^(free_memory|nr_cpus)' | tr -s ' ' | tr '\n' ' ')"

install_pkg rpms/signed-qubes-core-dom0-4.3.55-1.fc41.noarch.rpm && harness_fix
QF=0
for q in 50 30 20 10; do
    itest "B-t016-q$q" "$q" 1800 "$T16"
    verdict "B-t016-q$q"
    if raced "B-t016-q$q"; then QF=$q; break; fi
done
say "CPU quota that reproduces the openQA race on 4.3.55: ${QF}%"
if [ "$QF" != 0 ]; then
    for r in 2 3; do itest "B-t016-q$QF-r$r" "$QF" 1800 "$T16"; verdict "B-t016-q$QF-r$r"; done
    itest "B-tc21-q$QF" "$QF" 5400 "$T/TC_21_DispVM_Preload"; verdict "B-tc21-q$QF"
fi
itest B-tc04-tc10 0 1800 "$T/TC_04_DispVM" "$T/TC_10_DispVM_Misc"; verdict B-tc04-tc10
itest B-tc20-debian 0 3600 "$T/TC_20_DispVM_debian-13-xfce"; verdict B-tc20-debian

install_pkg rpms/C/qubes-core-dom0-4.3.55-1.C2.fc41.noarch.rpm && harness_fix
if [ "$QF" != 0 ]; then
    for r in 1 2 3; do itest "C-t016-q$QF-r$r" "$QF" 1800 "$T16"; verdict "C-t016-q$QF-r$r"; done
    itest "C-tc21-q$QF" "$QF" 5400 "$T/TC_21_DispVM_Preload"; verdict "C-tc21-q$QF"
fi
itest C-tc04-tc10 0 1800 "$T/TC_04_DispVM" "$T/TC_10_DispVM_Misc"; verdict C-tc04-tc10
itest C-tc20-debian 0 3600 "$T/TC_20_DispVM_debian-13-xfce"; verdict C-tc20-debian

install_pkg rpms/signed-qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
rpm -V qubes-core-dom0 > rpmV-after6.txt 2>&1
rpm -q qubes-core-dom0 > pkg-after6.txt
if diff -q rpmV-before6.txt rpmV-after6.txt >/dev/null && diff -q pkg-before6.txt pkg-after6.txt >/dev/null; then
    swaplog "END (session 6): $(cat pkg-after6.txt) restored, rpm -V same as before, test harness file restored by the reinstall, untracked domains: $(untracked | tr '\n' ' '), $(qvm-ls --raw-list | grep -c -E '^(test-inst|e2e-oqu)') test qubes left"
else
    swaplog "END (session 6) WITH DIFFERENCES: see $D/rpmV-before6.txt and rpmV-after6.txt"
fi
say "session6 done"
