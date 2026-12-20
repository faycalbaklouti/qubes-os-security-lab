#!/bin/bash
# One live arm on a fresh clone of arch-published (the published archlinux 4.3.0-202608190001 root image).
# Usage: arm.sh LABEL TEMPLATE PKGDIR [plain|hand|copy|files] [app] [normal]
set -u
LABEL=$1 T=$2 PKGS=$3 MODE=${4:-plain} APPQ=${5:-} NORMAL=${6:-}
D=/root/e2e/run
APP=$T-app
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() {
    local vm=$1 rc i
    shift
    for i in 1 2 3; do
        timeout "${RT:-900}" qvm-run -q -p --no-gui -u root "$vm" "$*"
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
    tar -C "$D/stage" -cf - tq.sh testrepo handkey.pub hand.pkg.tar.zst hand.pkg.tar.zst.sig "$(basename "$PKGS")" |
        r "$1" 'tar -C /root/in -xf - && rm -rf /root/testrepo && cp -r /root/in/testrepo /root/'
}
tq() { r "$T" "bash /root/in/tq.sh $*"; }

say "arm $LABEL: template $T, a fresh clone of arch-published; packages from $(basename "$PKGS"); mode $MODE"
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0 xen-runtime | tr '\n' ' '); ksm_run=$(cat /sys/kernel/mm/ksm/run)"
qvm-features arch-published template-release
(cd "$PKGS" && sha256sum qubes-vm-core-4*.pkg.tar.zst)
qvm-kill "$APP" >/dev/null 2>&1; qvm-remove -f "$APP" >/dev/null 2>&1
qvm-kill "$T" >/dev/null 2>&1; qvm-remove -f "$T" >/dev/null 2>&1
qvm-clone -q arch-published "$T" || { echo CLONE_FAILED; exit 1; }
start "$T" || { echo START_FAILED; exit 1; }
push "$T"
tq versions

say "before the upgrade"
case $MODE in
copy|files) say "GPGDir moved in pacman.conf ($MODE)"; tq movegpgdir "$MODE" ;;
hand) say "the user creates a master key and adds a repository key by hand"; tq handkey; tq verify /root/in/hand.pkg.tar.zst.sig ;;
esac
tq state "before"
tq verify /root/testrepo/forged.pkg.tar.zst.sig
tq testpkg

say "upgrade of the installed qubes-vm packages"
tq upgrade "/root/in/$(basename "$PKGS")"
tq versions | sed -n '2,3p'
tq state "after the upgrade"
tq verify /root/testrepo/forged.pkg.tar.zst.sig
[ "$MODE" = hand ] && tq verify /root/in/hand.pkg.tar.zst.sig
tq testpkg

say "the same upgrade once more"
tq upgrade "/root/in/$(basename "$PKGS")" | tail -3
tq state "after the second upgrade"

say "template shut down and started again"
stop "$T"; start "$T" || { echo START_FAILED; exit 1; }
tq state "after a restart"
tq verify /root/testrepo/forged.pkg.tar.zst.sig
[ "$MODE" = hand ] && tq verify /root/in/hand.pkg.tar.zst.sig
tq testpkg

if [ -n "$NORMAL" ]; then
    say "normal use: a copy of today's repositories, then the upgrade excluding the packages held back by QubesOS/qubes-issues#11425"
    r "$T" 'rm -rf /srv/mirror; mkdir -p /srv/mirror/repo'
    tar -C "$D/mirror" -cf - . | r "$T" 'tar -C /srv/mirror/repo -xf -'
    tq mirror
    tq realpkg
    RT=3600 tq fullupgrade
    tq install tree qubes-gpg-sign
    tq state "after the upgrade of all packages"
    tq testpkg
    say "template shut down and started again after the upgrade of all packages"
    stop "$T"; start "$T" || { echo START_FAILED; exit 1; }
    r "$T" 'uname -r; systemctl is-system-running'
    tq state "after a restart"
    tq testpkg
    tq realpkg
fi
stop "$T"

if [ -n "$APPQ" ]; then
    say "an app qube based on the template"
    qvm-create -q -C AppVM -t "$T" -l red --prop memory=600 --prop maxmem=600 "$APP"
    start "$APP" || { echo START_FAILED; exit 1; }
    r "$APP" 'rm -rf /root/in; mkdir -p /root/in'
    tar -C "$D/stage" -cf - tq.sh testrepo | r "$APP" 'tar -C /root/in -xf - && rm -rf /root/testrepo && cp -r /root/in/testrepo /root/'
    r "$APP" 'bash /root/in/tq.sh state "app qube"; bash /root/in/tq.sh verify /root/testrepo/forged.pkg.tar.zst.sig; bash /root/in/tq.sh testpkg; bash /root/in/tq.sh nonroot "app qube"'
    qvm-kill "$APP" >/dev/null 2>&1; qvm-remove -f "$APP" >/dev/null 2>&1
fi
say "end $LABEL"
