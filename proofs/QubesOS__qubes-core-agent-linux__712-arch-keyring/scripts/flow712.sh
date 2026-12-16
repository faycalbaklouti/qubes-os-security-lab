#!/bin/bash
set -u
LABEL=$1 T=$2 PKGS=$3
D=/root/rccal
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() {
    local vm=$1 rc i
    shift
    for i in 1 2 3; do
        timeout "${RT:-600}" qvm-run -q -p --no-gui -u root "$vm" "$*"
        rc=$?
        [ $rc -ne 125 ] && return $rc
        sleep 15
    done
    return $rc
}
start() {
    local vm=$1 i
    for i in 1 2 3 4 5 6; do
        qvm-check -q --running "$vm" 2>/dev/null && break
        qvm-start -q "$vm" && break
        sleep 30
    done
    qvm-check -q --running "$vm" 2>/dev/null || return 1
    for i in $(seq 1 90); do
        timeout 60 qvm-run -q -p --no-gui -u root "$vm" true >/dev/null 2>&1 && return 0
        sleep 5
    done
    return 1
}
stop() { qvm-shutdown --wait --timeout 300 "$1" >/dev/null 2>&1 || qvm-kill "$1"; }
tq() { r "$T" "bash /root/in/tq.sh $*"; }

say "arm $LABEL: template $T, a fresh clone of the published archlinux template; one pacman transaction upgrades archlinux-keyring and the qubes-vm packages"
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0 xen-runtime | tr '\n' ' ')"
(cd "$PKGS" && sha256sum qubes-vm-core-4*.pkg.tar.zst)
qvm-kill "$T" >/dev/null 2>&1; qvm-remove -f "$T" >/dev/null 2>&1
qvm-clone -q archlinux "$T" || { echo CLONE_FAILED; exit 1; }
start "$T" || { echo START_FAILED; exit 1; }
r "$T" 'rm -rf /root/in; mkdir -p /root/in'
tar -C $D -cf - tq.sh testrepo pacman-test.conf "$(basename "$PKGS")" | r "$T" 'tar -C /root/in -xf - && cp -r /root/in/testrepo /root/ && cp /root/in/pacman-test.conf /root/'
tq versions
tq state "before"
tq testpkg

say "the built packages as a local repository that pacman reads before the others"
tq localrepo "/root/in/$(basename "$PKGS")"

say "one transaction: archlinux-keyring and the qubes-vm packages"
RT=1800 tq together
tq versions | sed -n '2,3p'
tq state "after that transaction"
tq verify /root/testrepo/forged.pkg.tar.zst.sig
tq testpkg
tq realpkg

say "template shut down and started again"
stop "$T"; start "$T" || { echo START_FAILED; exit 1; }
tq state "after a restart"
tq verify /root/testrepo/forged.pkg.tar.zst.sig
tq testpkg
tq realpkg
stop "$T"
say "end $LABEL"
