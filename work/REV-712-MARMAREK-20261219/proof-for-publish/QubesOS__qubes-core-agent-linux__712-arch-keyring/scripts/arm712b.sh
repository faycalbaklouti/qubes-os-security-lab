#!/bin/bash
set -u
LABEL=$1 T=$2 PKGS=$3 HAND=${4:-}
D=/root/rccal
APP=arch-app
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
push() {
    r "$1" 'rm -rf /root/in; mkdir -p /root/in'
    tar -C $D -cf - tq.sh testrepo pacman-test.conf handkey.pub hand.pkg.tar.zst hand.pkg.tar.zst.sig "$(basename "$PKGS")" | r "$1" 'tar -C /root/in -xf - && cp -r /root/in/testrepo /root/ && cp /root/in/pacman-test.conf /root/in/handkey.pub /root/'
}
tq() { r "$T" "bash /root/in/tq.sh $*"; }

say "arm $LABEL: template $T, a fresh clone of the published archlinux template; packages from $(basename "$PKGS")"
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0 xen-runtime | tr '\n' ' ')"
qvm-template info --installed archlinux 2>/dev/null | grep -E '^(Name|Version|Release|Repository)' | tr -s ' ' | tr '\n' ';'; echo
(cd "$PKGS" && sha256sum qubes-vm-core-4*.pkg.tar.zst)
qvm-kill "$APP" >/dev/null 2>&1; qvm-remove -f "$APP" >/dev/null 2>&1
qvm-kill "$T" >/dev/null 2>&1; qvm-remove -f "$T" >/dev/null 2>&1
qvm-clone -q archlinux "$T" || { echo CLONE_FAILED; exit 1; }
start "$T" || { echo START_FAILED; exit 1; }
push "$T"
tq versions

say "before the upgrade"
if [ -n "$HAND" ]; then
    say "the user creates a master key and adds a repository key by hand"
    tq handkey
    tq verify /root/in/hand.pkg.tar.zst.sig
fi
tq state "before"
tq verify /root/testrepo/forged.pkg.tar.zst.sig
tq testpkg
tq realpkg

say "upgrade of the installed qubes-vm packages"
tq upgrade "/root/in/$(basename "$PKGS")"
tq versions | sed -n '2,3p'
tq state "after the upgrade"
tq verify /root/testrepo/forged.pkg.tar.zst.sig
[ -n "$HAND" ] && tq verify /root/in/hand.pkg.tar.zst.sig
tq testpkg
tq realpkg

say "the same upgrade once more"
tq upgrade "/root/in/$(basename "$PKGS")" | tail -3
tq state "after the second upgrade"

say "template shut down and started again"
stop "$T"; start "$T" || { echo START_FAILED; exit 1; }
tq state "after a restart"
tq verify /root/testrepo/forged.pkg.tar.zst.sig
[ -n "$HAND" ] && tq verify /root/in/hand.pkg.tar.zst.sig
tq testpkg
tq realpkg
stop "$T"

say "an app qube based on the template"
qvm-create -q -C AppVM -t "$T" -l red --prop memory=600 --prop maxmem=600 "$APP"
start "$APP" || { echo START_FAILED; exit 1; }
r "$APP" 'rm -rf /root/in; mkdir -p /root/in'
tar -C $D -cf - tq.sh testrepo pacman-test.conf | r "$APP" 'tar -C /root/in -xf - && cp -r /root/in/testrepo /root/ && cp /root/in/pacman-test.conf /root/'
r "$APP" 'bash /root/in/tq.sh state "app qube"; bash /root/in/tq.sh verify /root/testrepo/forged.pkg.tar.zst.sig; bash /root/in/tq.sh testpkg'
qvm-kill "$APP" >/dev/null 2>&1; qvm-remove -f "$APP" >/dev/null 2>&1
say "end $LABEL"
