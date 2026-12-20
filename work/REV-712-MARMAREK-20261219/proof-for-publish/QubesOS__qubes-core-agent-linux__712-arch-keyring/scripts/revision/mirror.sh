#!/bin/bash
# Local copy of today's Arch and Qubes R4.3 repositories for the template's normal-use checks on a host whose qubes have no network.
# Runs in an Arch container with the template's local package database; pacman checks every signature while it downloads.
set -u
MIR=https://geo.mirror.pkgbuild.com
M=/m
KEY=/key/qubes-repo-archlinux-key-4.3.asc
echo "== mirror of today's repositories, container $(hostname), $(date -u +%FT%TZ)"
echo "Arch mirror lastupdate: $(curl -sS $MIR/lastupdate) lastsync: $(curl -sS $MIR/lastsync)"
pacman-key --init >/dev/null 2>&1; pacman-key --populate archlinux >/dev/null 2>&1
pacman-key --add "$KEY" >/dev/null 2>&1; pacman-key --lsign-key F3DFBD70558A3F45F01A7BA3AB187C9F85BDFCC0 >/dev/null 2>&1
rm -rf $M/db $M/pkgs $M/repo; mkdir -p $M/db $M/pkgs $M/repo
tar -xzf /in/localdb.tar.gz -C $M/db
cat > /m/mirror.conf <<EOF
[options]
HoldPkg = pacman glibc
Architecture = auto
DBPath = $M/db/
CacheDir = $M/pkgs/
SigLevel = Required DatabaseOptional
LocalFileSigLevel = Optional
[core]
Server = $MIR/\$repo/os/\$arch
[extra]
Server = $MIR/\$repo/os/\$arch
[multilib]
SigLevel = PackageRequired
Server = $MIR/\$repo/os/\$arch
[qubes-r4.3-current]
Server = https://archlinux.qubes-os.org/r4.3/current/vm/archlinux/pkgs
EOF
pacman --config /m/mirror.conf -Sy 2>&1 | tail -6
echo "== a plain upgrade (it stops on QubesOS/qubes-issues#11425)"
pacman --config /m/mirror.conf -Sup --print-format '%r/%n %v' 2>&1 | grep -E 'unable|error|could not' | head
IGN=${IGN:-xorg-server,xorg-server-common}
echo "== the upgrade excluding $IGN"
pacman --config /m/mirror.conf -Sup --ignore "$IGN" --print-format '%r %n %v %s' > /m/upgrade.list 2>/m/upgrade.err; echo "rc=$? packages=$(grep -c . /m/upgrade.list) bytes=$(awk '{s+=$4} END {print s}' /m/upgrade.list)"
grep -E 'unable|error|warning' /m/upgrade.err | head
for p in tzdata qubes-vm-utils ${EXTRA:-}; do pacman --config /m/mirror.conf -Sp --print-format '%r %n %v %s' "$p" 2>&1; done
[ -n "${DOWNLOAD:-}" ] || exit 0
pacman --config /m/mirror.conf -Suw --noconfirm --ignore "$IGN" >/m/download.log 2>&1; echo "download of the upgrade rc=$?"
pacman --config /m/mirror.conf -Sw --noconfirm tzdata qubes-vm-utils ${EXTRA:-} >>/m/download.log 2>&1; echo "download of the extra packages rc=$?"
grep -E '^error|invalid|corrupted|unknown trust' /m/download.log | head
cp $M/db/sync/*.db $M/repo/; cp $M/db/sync/*.sig $M/repo/ 2>/dev/null
cp $M/pkgs/* $M/repo/
echo "files in the copy: $(ls $M/repo | wc -l), signatures: $(ls $M/repo | grep -c '\.sig$'), bytes: $(du -sb $M/repo | cut -f1)"
(cd $M/repo && sha256sum *.db) | sed 's/^/  /'
echo "== done $(date -u +%FT%TZ)"
