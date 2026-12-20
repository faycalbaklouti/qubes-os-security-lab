#!/bin/bash
set -u
T=arch-revision
r() { timeout 900 qvm-run -q -p --no-gui -u root "$T" "$*"; }
echo "== diag on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-check -q --running "$T" || qvm-start -q "$T"
r 'pacman -Syu --noconfirm --ignore xorg-server,xorg-server-common 2>&1 | grep -v -E "^( |\(|$)" | tail -25'
r 'pacman -Su --print --ignore xorg-server,xorg-server-common 2>&1 | grep -v "^file://" | head'
