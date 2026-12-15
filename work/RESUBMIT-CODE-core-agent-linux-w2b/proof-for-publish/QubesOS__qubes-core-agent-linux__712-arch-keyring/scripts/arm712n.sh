#!/bin/bash
set -u
LABEL=$1 T=$2 PKGS=$3
D=/root/rccal
APP=arch-app
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() { timeout "${RT:-600}" qvm-run -q -p --no-gui -u root "$1" "${@:2}"; }
start() {
    local vm=$1 i
    for i in 1 2 3 4 5 6; do qvm-check -q --running "$vm" 2>/dev/null && break; qvm-start -q "$vm" && break; sleep 30; done
    for i in $(seq 1 90); do timeout 60 qvm-run -q -p --no-gui -u root "$vm" true >/dev/null 2>&1 && return 0; sleep 5; done
    return 1
}
stop() { qvm-shutdown --wait --timeout 300 "$1" >/dev/null 2>&1 || qvm-kill "$1"; }
say "arm $LABEL: template $T, a fresh clone of the published archlinux template; packages from $(basename "$PKGS"); the template is shut down right after the upgrade"
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
(cd "$PKGS" && sha256sum qubes-vm-core-4*.pkg.tar.zst)
qvm-kill "$APP" >/dev/null 2>&1; qvm-remove -f "$APP" >/dev/null 2>&1
qvm-kill "$T" >/dev/null 2>&1; qvm-remove -f "$T" >/dev/null 2>&1
qvm-clone -q archlinux "$T" || { echo CLONE_FAILED; exit 1; }
start "$T" || { echo START_FAILED; exit 1; }
r "$T" 'rm -rf /root/in; mkdir -p /root/in'
tar -C $D -cf - tq.sh testrepo pacman-test.conf "$(basename "$PKGS")" | r "$T" 'tar -C /root/in -xf - && cp -r /root/in/testrepo /root/ && cp /root/in/pacman-test.conf /root/'
r "$T" 'bash /root/in/tq.sh versions; bash /root/in/tq.sh nonroot before the upgrade'
say "upgrade, then the check as a normal user before any other gpg call"
r "$T" "bash /root/in/tq.sh upgrade /root/in/$(basename "$PKGS") | grep -E 'pacman -U|Removed|still trusts|Removing|exit'; bash /root/in/tq.sh nonroot right after the upgrade"
stop "$T"
say "an app qube based on the template, shut down right after the upgrade: the same check first"
qvm-create -q -C AppVM -t "$T" -l red --prop memory=600 --prop maxmem=600 "$APP"
start "$APP" || { echo START_FAILED; exit 1; }
r "$APP" 'rm -rf /root/in; mkdir -p /root/in'
tar -C $D -cf - tq.sh testrepo pacman-test.conf | r "$APP" 'tar -C /root/in -xf - && cp -r /root/in/testrepo /root/ && cp /root/in/pacman-test.conf /root/'
r "$APP" 'bash /root/in/tq.sh nonroot app qube; bash /root/in/tq.sh state app qube; bash /root/in/tq.sh verify /root/testrepo/forged.pkg.tar.zst.sig; bash /root/in/tq.sh testpkg; bash /root/in/tq.sh realpkg'
qvm-kill "$APP" >/dev/null 2>&1; qvm-remove -f "$APP" >/dev/null 2>&1
say "end $LABEL"
