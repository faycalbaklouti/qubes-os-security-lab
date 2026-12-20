#!/bin/bash
# Normal use on the repaired template of the "revision" arm: the upgrade excluding the X server packages that
# QubesOS/qubes-issues#11425 holds back, installs from the Arch and Qubes repositories, then a restart.
set -u
D=/root/e2e/run
T=arch-revision
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() { timeout "${RT:-900}" qvm-run -q -p --no-gui -u root "$T" "$*"; }
tq() { r "bash /root/in/tq.sh $*"; }
stop() { qvm-shutdown --wait --timeout 300 "$T" >/dev/null 2>&1 || qvm-kill "$T"; }
start() { qvm-check -q --running "$T" || qvm-start -q "$T"; for i in $(seq 1 90); do timeout 60 qvm-run -q -p --no-gui -u root "$T" true >/dev/null 2>&1 && return 0; sleep 5; done; return 1; }
say "normal use on $T (repaired by qubes-vm-core 4.3.48-6 in the arm \"revision\"); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run)"
start || { echo START_FAILED; exit 1; }
r 'cat > /root/in/tq.sh' < "$D/stage/tq.sh"
tq versions
tq state "before the upgrade of all packages"
tq mirror
RT=3600 tq fullupgrade
tq install tree qubes-gpg-sign
tq state "after the upgrade of all packages"
tq verify /root/testrepo/forged.pkg.tar.zst.sig
tq testpkg
say "template shut down and started again"
stop; start || { echo START_FAILED; exit 1; }
r 'uname -r; pacman -Q qubes-vm-core archlinux-keyring pacman linux 2>/dev/null | tr "\n" ";"; echo; systemctl is-system-running'
tq state "after a restart"
tq testpkg
tq realpkg
stop
say "end normal use"
