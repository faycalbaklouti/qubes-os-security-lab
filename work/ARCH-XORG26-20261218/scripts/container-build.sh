#!/bin/bash
set -euo pipefail
QREL="$1"
WT="$2"
exec > /work/out/$WT/build.log 2>&1
echo "== container build $WT for Qubes repo $QREL, $(date -u +%FT%TZ)"
uname -r
printf 'Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch\nServer = https://mirror.hetzner.com/archlinux/$repo/os/$arch\n' > /etc/pacman.d/mirrorlist
sed -i 's/^#\?ParallelDownloads.*/ParallelDownloads = 8/' /etc/pacman.conf
pacman-key --init > /dev/null 2>&1
pacman-key --populate archlinux > /dev/null 2>&1
pacman -Syu --noconfirm > /work/out/$WT/pacman-syu.log 2>&1
echo "== pacman -Syu done"
if [ "$QREL" = devel ]; then KEY=/work/keys/qubes-repo-archlinux-key-rdevel.asc; VS=devel; else KEY=/work/keys/qubes-repo-archlinux-key-r$QREL.asc; VS=r$QREL; fi
FPR=$(gpg --with-colons --show-key "$KEY" | grep ^fpr: | head -1 | cut -d : -f 10)
pacman-key --add - < "$KEY" > /dev/null 2>&1
pacman-key --lsign "$FPR" > /dev/null 2>&1
echo "== Qubes repo key $FPR"
cat >> /etc/pacman.conf <<EOF

[qubes-$VS-current-testing]
Server = https://archlinux.qubes-os.org/$VS/current-testing/vm/archlinux/pkgs

[qubes-$VS-current]
Server = https://archlinux.qubes-os.org/$VS/current/vm/archlinux/pkgs
EOF
pacman -Sy --noconfirm > /dev/null
useradd -m builder
echo 'builder ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/builder
mkdir -p /home/builder/b
cp -a /work/$WT/. /home/builder/b/
rm -f /home/builder/b/.git
cp /work/out/$WT/PKGBUILD /work/out/$WT/*.tar.gz /home/builder/b/
chown -R builder: /home/builder/b
echo "== makepkg (builderv2 makepkg-x86_64.conf), $(date -u +%FT%TZ)"
su builder -c 'cd ~/b && makepkg --config /work/scripts/makepkg-x86_64.conf --syncdeps --noconfirm' > /work/out/$WT/makepkg.log 2>&1 && echo "makepkg rc=0" || { echo "makepkg rc=$?"; tail -80 /work/out/$WT/makepkg.log; exit 1; }
echo "== versions used"
pacman -Q xorg-server-devel xorg-util-macros libpulse pipewire gcc qubes-vm-gui-common qubes-libvchan-xen qubes-db-vm 2>&1
echo "== xorg-server.pc ABI variables"
for abi in videodrv xinput extension; do echo "abi_$abi=$(pkg-config --variable=abi_$abi xorg-server)"; done
echo "== built packages"
for p in /home/builder/b/*.pkg.tar.zst; do echo "-- $(basename $p)"; bsdtar -xOf "$p" .PKGINFO | grep -E "^(pkgver|depend|provides|conflict) "; done
echo "== Xorg modules in qubes-vm-gui"
bsdtar -tf /home/builder/b/qubes-vm-gui-*-x86_64.pkg.tar.zst | grep -E "xorg/modules"
cp /home/builder/b/*.pkg.tar.zst /work/out/$WT/
echo "== compiler diagnostics from the Xorg driver directories"
grep -n -E "(xf86-video-dummy|xf86-input-mfndev|xf86-qubes-common|dummy_driver|qubes\.c|dummy_cursor|dummy_dga|dummy\.h).*(warning|error):" /work/out/$WT/makepkg.log | head -60 || echo "(none)"
echo "== all warning/error lines: $(grep -c -E "(warning|error):" /work/out/$WT/makepkg.log || true)"
echo "== done $(date -u +%FT%TZ)"
