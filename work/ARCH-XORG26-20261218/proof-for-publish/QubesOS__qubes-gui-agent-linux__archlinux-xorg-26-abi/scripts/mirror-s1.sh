#!/bin/bash
set -euo pipefail
exec > /work/mirror/s1.log 2>&1
echo "== S1 mirror: Arch archive 2026/12/17 + Qubes r4.3-current, $(date -u +%FT%TZ)"
pacman-key --init > /dev/null 2>&1
pacman-key --populate archlinux > /dev/null 2>&1
KEY=/work/keys/qubes-repo-archlinux-key-r4.3.asc
FPR=$(gpg --with-colons --show-key "$KEY" | grep ^fpr: | head -1 | cut -d : -f 10)
pacman-key --add - < "$KEY" > /dev/null 2>&1
pacman-key --lsign "$FPR" > /dev/null 2>&1
M=/work/mirror/s1
rm -rf $M; mkdir -p $M/db $M/pkgs
tar -xzf /work/mirror/template-localdb.tar.gz -C $M/db
A=https://archive.archlinux.org/repos/2026/12/17
cat > /work/mirror/s1.conf <<EOF
[options]
HoldPkg     = pacman glibc
Architecture = auto
DBPath = $M/db/
CacheDir = $M/pkgs/
ParallelDownloads = 8
SigLevel    = Required DatabaseOptional
LocalFileSigLevel = Optional
[core]
Server = $A/\$repo/os/\$arch
[extra]
Server = $A/\$repo/os/\$arch
[multilib]
SigLevel = PackageRequired
Server = $A/\$repo/os/\$arch
[qubes-r4.3-current]
Server = https://archlinux.qubes-os.org/r4.3/current/vm/archlinux/pkgs
EOF
pacman --config /work/mirror/s1.conf -Syuw --noconfirm > /work/mirror/s1-syuw.log 2>&1 && echo "pacman -Syuw rc=0" || { echo "pacman -Syuw failed"; tail -30 /work/mirror/s1-syuw.log; exit 1; }
grep -E "^(Packages|Total Download|Total Installed|Net Upgrade)" /work/mirror/s1-syuw.log | head; grep -E "^Packages" -A0 /work/mirror/s1-syuw.log | head -2
echo "== packages that the upgrade touches (X and Qubes)"
grep -o -E "(xorg-server|xorg-server-common|xf86-input-libinput|qubes-vm-gui|qubes-vm-core)-[0-9][^ ]*" /work/mirror/s1-syuw.log | sort -u
ls $M/pkgs | wc -l; du -sh $M/pkgs
echo "sig files: $(ls $M/pkgs | grep -c '\.sig$')"
for r in core extra multilib qubes-r4.3-current; do echo "$r.db sha256 $(sha256sum $M/db/sync/$r.db | cut -d' ' -f1) PGPSIG entries: $(bsdtar -xOf $M/db/sync/$r.db '*/desc' 2>/dev/null | grep -c '%PGPSIG%')"; done
mkdir -p $M/repo
cp $M/db/sync/*.db $M/repo/
cp -l $M/pkgs/* $M/repo/ 2>/dev/null || cp $M/pkgs/* $M/repo/
echo "repo dir: $(ls $M/repo | wc -l) files, $(du -sh $M/repo | cut -f1)"
echo "== done $(date -u +%FT%TZ)"
