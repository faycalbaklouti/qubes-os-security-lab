#!/bin/bash
# Second part of normal use on the same clones: the upgrade of all packages brought back the Qubes repository's real
# server line (no network on this host), so point pacman at the local copy again, then install and download-check.
set -u
LABEL=$1 T=$2
ts() { date -u +%FT%TZ; }
say() { printf '\n### %s  [%s]\n' "$*" "$(ts)"; }
r() { timeout "${RT:-900}" qvm-run -q -p --no-gui -u root "$T" "$*"; }
tq() { r "bash /root/in/tq.sh $*"; }
start() { qvm-check -q --running "$T" || qvm-start -q "$T"; for i in $(seq 1 90); do timeout 60 qvm-run -q -p --no-gui -u root "$T" true >/dev/null 2>&1 && return 0; sleep 5; done; return 1; }
say "normal use $LABEL, part 2: template $T after the upgrade of all packages and a restart; dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
start || { echo START_FAILED; exit 1; }
r 'grep -h ^Server /etc/pacman.d/90-qubes-current.conf; ls -l /etc/pacman.d/90-qubes-current.conf'
tq mirror
tq realpkg
tq install tree qubes-gpg-sign
tq state "after the installs"
tq testpkg
qvm-shutdown --wait --timeout 300 "$T" >/dev/null 2>&1 || qvm-kill "$T"
say "end normal use $LABEL, part 2"
