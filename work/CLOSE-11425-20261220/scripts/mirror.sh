#!/bin/bash
set -u
exec > /work/logs/mirror.log 2>&1
echo "== mirror of today's repositories, container $(hostname), $(date -u +%FT%TZ)"
MIR=https://geo.mirror.pkgbuild.com
echo "Arch mirror lastupdate: $(curl -sS $MIR/lastupdate) ($(date -u -d @$(curl -sS $MIR/lastupdate) +%FT%TZ)) lastsync: $(curl -sS $MIR/lastsync)"
pacman-key --init >/dev/null 2>&1; pacman-key --populate archlinux >/dev/null 2>&1
KEY=/work/qubes-repo-archlinux-key-r4.3.asc
FPR=$(gpg --with-colons --show-key "$KEY" | grep ^fpr: | head -1 | cut -d : -f 10)
pacman-key --add - < "$KEY" >/dev/null 2>&1; pacman-key --lsign "$FPR" >/dev/null 2>&1; echo "qubes r4.3 key $FPR"
M=/work/m; rm -rf $M; mkdir -p $M/db $M/pkgs $M/repo
tar -xzf /work/c11425-localdb.tar.gz -C $M/db
mk() { cat <<EOF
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
}
mk > /work/stock.conf
{ mk; printf '[qubes-r4.3-current-testing]\nServer = https://archlinux.qubes-os.org/r4.3/current-testing/vm/archlinux/pkgs\n'; } > /work/testing.conf
pacman --config /work/stock.conf -Sy 2>&1 | tail -6
echo "== sync db versions"
for p in xorg-server xorg-server-common xf86-input-libinput qubes-vm-gui; do pacman --config /work/stock.conf -Si $p 2>/dev/null | grep -E '^(Repository|Version|Provides|Depends On|Conflicts With|Build Date)' | sed "s/^/$p: /"; done
echo "== stock repos (core extra multilib qubes-r4.3-current): pacman -Syuw"
pacman --config /work/stock.conf -Suw --noconfirm 2>&1 | grep -E 'error|breaks|unable|::|rc' | head -20; echo "rc=${PIPESTATUS[0]}"
echo "== with qubes-r4.3-current-testing too: pacman -Syuw"
pacman --config /work/testing.conf -Syuw --noconfirm 2>&1 | grep -E 'error|breaks|unable|::' | head -20; echo "rc=${PIPESTATUS[0]}"
cp $M/db/sync/core.db $M/db/sync/extra.db $M/db/sync/multilib.db $M/db/sync/qubes-r4.3-current.db $M/repo/
for r in core extra multilib qubes-r4.3-current; do echo "$r.db sha256 $(sha256sum $M/repo/$r.db | cut -d' ' -f1)"; done
echo "== done $(date -u +%FT%TZ)"
