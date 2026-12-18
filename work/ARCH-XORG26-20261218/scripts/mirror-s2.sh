#!/bin/bash
set -euo pipefail
exec > /work/mirror/s2.log 2>&1
echo "== S2 mirror: current Arch mirror + Qubes r4.3-current + qubes-test, $(date -u +%FT%TZ)"
MIR=https://geo.mirror.pkgbuild.com
echo "Arch mirror lastupdate: $(curl -sS $MIR/lastupdate) lastsync: $(curl -sS $MIR/lastsync)"
pacman-key --init > /dev/null 2>&1
pacman-key --populate archlinux > /dev/null 2>&1
KEY=/work/keys/qubes-repo-archlinux-key-r4.3.asc
FPR=$(gpg --with-colons --show-key "$KEY" | grep ^fpr: | head -1 | cut -d : -f 10)
pacman-key --add - < "$KEY" > /dev/null 2>&1
pacman-key --lsign "$FPR" > /dev/null 2>&1
M=/work/mirror/s2
QT=/work/mirror/qubes-test
rm -rf $M $QT; mkdir -p $M/db $M/pkgs $QT
tar -xzf /work/mirror/base-localdb.tar.gz -C $M/db
cp /work/out/w43/*.pkg.tar.zst $QT/
repo-add -q $QT/qubes-test.db.tar.gz $QT/*.pkg.tar.zst
ls -la $QT
head_opts() { cat <<EOF
[options]
HoldPkg     = pacman glibc
Architecture = auto
DBPath = $M/db/
CacheDir = $M/pkgs/
ParallelDownloads = 8
SigLevel    = Required DatabaseOptional
LocalFileSigLevel = Optional
[core]
Server = $MIR/\$repo/os/\$arch
[extra]
Server = $MIR/\$repo/os/\$arch
[multilib]
SigLevel = PackageRequired
Server = $MIR/\$repo/os/\$arch
EOF
}
{ head_opts; printf '[qubes-r4.3-current]\nServer = https://archlinux.qubes-os.org/r4.3/current/vm/archlinux/pkgs\n'; } > /work/mirror/s2-stock.conf
{ head_opts; printf '[qubes-test]\nSigLevel = Optional TrustAll\nServer = file://%s\n[qubes-r4.3-current]\nServer = https://archlinux.qubes-os.org/r4.3/current/vm/archlinux/pkgs\n' "$QT"; } > /work/mirror/s2-fix.conf
echo "== stock repos: dependency check (expect the user's error)"
pacman --config /work/mirror/s2-stock.conf -Syuw --noconfirm > /work/mirror/s2-stock-syuw.log 2>&1 && echo "rc=0 (unexpected)" || echo "rc=$? (expected failure)"
grep -E "error|breaks|::" /work/mirror/s2-stock-syuw.log | head -12
echo "== fix repos: download everything a full upgrade needs"
pacman --config /work/mirror/s2-fix.conf -Syuw --noconfirm > /work/mirror/s2-fix-syuw.log 2>&1 && echo "rc=0" || { echo "rc=$?"; tail -30 /work/mirror/s2-fix-syuw.log; exit 1; }
grep -E "^(Packages|Total Download)" /work/mirror/s2-fix-syuw.log | cut -c1-2000
pacman --config /work/mirror/s2-fix.conf -Sw --noconfirm xorg-xev xclip > /work/mirror/s2-tools.log 2>&1 && echo "tools rc=0" || { echo "tools rc=$?"; tail -20 /work/mirror/s2-tools.log; exit 1; }
grep -E "^(Packages|Total Download)" /work/mirror/s2-tools.log
mkdir -p $M/repo
cp $M/db/sync/* $M/repo/
cp $QT/* $M/repo/
cp $M/pkgs/* $M/repo/
for r in core extra multilib qubes-r4.3-current; do echo "$r.db sha256 $(sha256sum $M/repo/$r.db | cut -d' ' -f1)"; done
echo "xorg in s2 extra.db: $(bsdtar -tf $M/repo/extra.db | grep -E '^(xorg-server|xorg-server-common|xf86-input-libinput)-[0-9][^/]*/$' | tr '\n' ' ')"
echo "repo dir: $(ls $M/repo | wc -l) files, $(du -sh $M/repo | cut -f1)"
echo "== done $(date -u +%FT%TZ)"
