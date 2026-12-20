#!/bin/bash
# Normal use, stock package and this commit side by side: fresh clone, upgrade of the qubes-vm packages, restart, then
# the upgrade of all packages from today's repositories (excluding the X server packages QubesOS/qubes-issues#11425 holds back).
set -u
LABEL=$1 T=$2 PKGS=$3
D=/root/e2e/run
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() { timeout "${RT:-900}" qvm-run -q -p --no-gui -u root "$T" "$*"; }
tq() { r "bash /root/in/tq.sh $*"; }
stop() { qvm-shutdown --wait --timeout 300 "$T" >/dev/null 2>&1 || qvm-kill "$T"; }
start() { qvm-check -q --running "$T" || qvm-start -q "$T"; for i in $(seq 1 90); do timeout 60 qvm-run -q -p --no-gui -u root "$T" true >/dev/null 2>&1 && return 0; sleep 5; done; return 1; }
say "normal use $LABEL: template $T, a fresh clone of arch-published; packages from $(basename "$PKGS"); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run)"
qvm-kill "$T" >/dev/null 2>&1; qvm-remove -f "$T" >/dev/null 2>&1
qvm-clone -q arch-published "$T" || { echo CLONE_FAILED; exit 1; }
start || { echo START_FAILED; exit 1; }
r 'rm -rf /root/in; mkdir -p /root/in'
tar -C "$D/stage" -cf - tq.sh testrepo "$(basename "$PKGS")" | r 'tar -C /root/in -xf - && rm -rf /root/testrepo && cp -r /root/in/testrepo /root/'
tq versions
tq upgrade "/root/in/$(basename "$PKGS")" | grep -E 'pacman -U|Removed|Removing|exit'
tq versions | sed -n '2,3p'
say "template shut down and started again, so the ramfs is empty as after any boot"
stop; start || { echo START_FAILED; exit 1; }
tq state "before the upgrade of all packages"
r 'rm -rf /srv/mirror; mkdir -p /srv/mirror/repo'
tar -C "$D/mirror" -cf - . | r 'tar -C /srv/mirror/repo -xf -'
tq mirror
tq realpkg
r 'ls -l /etc/pacman.d/90-qubes-current.conf'
RT=3600 tq fullupgrade
r 'n=$(grep -n "Running .*pacman -Syu --noconfirm --ignore" /var/log/pacman.log | tail -1 | cut -d: -f1); tail -n +$n /var/log/pacman.log | grep -E "ALPM-SCRIPTLET\] (==> ERROR|ln:|error)|\[ALPM\] (warning|error)" | sed "s/^/  log: /"'
tq install tree qubes-gpg-sign
tq state "after the upgrade of all packages"
tq testpkg
say "template shut down and started again"
stop; start || { echo START_FAILED; exit 1; }
r 'uname -r; pacman -Q qubes-vm-core archlinux-keyring pacman systemd 2>/dev/null | tr "\n" ";"; echo; systemctl is-system-running'
tq state "after a restart"
tq testpkg
tq realpkg
stop
say "end normal use $LABEL"
