
set -e
W=/srv/qubes-lab/runs/completion-20261212/EXP-U54-BSD-GUESTS-ver/work/release
OUT=/srv/qubes-lab/runs/completion-20261212/EXP-U54-BSD-GUESTS-ver/logs/01-independent-static.log
exec > "$OUT" 2>&1

echo "=== HOST ==="
hostname
cat /proc/sys/kernel/random/boot_id
date -u

cd "$W"
echo "=== GPG & RPM CHECK ==="
GNUPGHOME="$W/gnupg"
rm -rf "$GNUPGHOME" && mkdir -m 700 "$GNUPGHOME"
export GNUPGHOME
gpg --batch --show-keys --with-subkey-fingerprints RPM-GPG-KEY-qubes-bsd-guests
gpg --batch --import RPM-GPG-KEY-qubes-bsd-guests
gpg --batch --verify SHA256SUMS.asc
gpg --batch --verify repomd.xml.asc repomd.xml
sha256sum -c SHA256SUMS || true
cmp RPM-GPG-KEY-qubes-bsd-guests site-RPM-GPG-KEY && echo "KEY_MATCHES_SITE"
cmp RPM-GPG-KEY-qubes-bsd-guests ../qubes-bsd-guests/dom0/RPM-GPG-KEY-qubes-bsd-guests && echo "KEY_MATCHES_GIT"
cmp site-qubes-bsd-guests.repo ../qubes-bsd-guests/dom0/qubes-bsd-guests.repo && echo "REPO_MATCHES_GIT"

rm -rf "$W/rpmdb" && mkdir -p "$W/rpmdb"
rpmkeys --dbpath="$W/rpmdb" --import RPM-GPG-KEY-qubes-bsd-guests
rpmkeys --dbpath="$W/rpmdb" --checksig -v qubes-template-openbsd-8-8.0.1-1.noarch.rpm

echo "=== EXTRACT RPM & ROOT.IMG ==="
rm -rf "$W/ext" && mkdir -p "$W/ext"
(cd "$W/ext" && rpm2cpio "$W/qubes-template-openbsd-8-8.0.1-1.noarch.rpm" | cpio -idmv)
ls -la "$W/ext/var/lib/qubes/vm-templates/openbsd-8/"
cat "$W/ext/var/lib/qubes/vm-templates/openbsd-8/template.conf"
cat "$W/ext/var/lib/qubes/vm-templates/openbsd-8/root.img.part."* | tar -xSf - -C "$W/ext"
sha256sum "$W/ext/root.img"

echo "=== INSPECT UFS2 IMAGE ==="
IMG="$W/ext/root.img"
mmls "$IMG"
mmls -t bsd -o 532544 "$IMG"
mkdir -p "$W/bins" "$W/sp-ext"

extract_ufs() {
  local ufs_path="$1"
  local dst="$2"
  local ino
  ino=$(ifind -o 532544 -n "$ufs_path" "$IMG" 2>/dev/null | head -1)
  echo "EXTRACT $ufs_path -> ino=$ino -> $dst"
  [ -n "$ino" ] && icat -o 532544 "$IMG" "$ino" > "$dst"
}

extract_ufs "/usr/lib/libc.so.104.0" "$W/bins/img-libc.so.104.0"
extract_ufs "/usr/lib/libz.so.7.2" "$W/bins/img-libz.so.7.2"
extract_ufs "/usr/X11R6/lib/libXpm.so.10.0" "$W/bins/img-libXpm.so.10.0"
extract_ufs "/usr/X11R6/lib/libX11.so.19.0" "$W/bins/img-libX11.so.19.0"
extract_ufs "/usr/X11R6/bin/Xorg" "$W/bins/img-Xorg"
extract_ufs "/usr/local/libexec/qubes/qubes-img-rgba" "$W/bins/img-qubes-img-rgba"
extract_ufs "/usr/local/libexec/qubes/qubes-set-monitor-layout" "$W/bins/img-qubes-set-monitor-layout"
extract_ufs "/usr/local/libexec/qubes/qgui-xwin" "$W/bins/img-qgui-xwin"
extract_ufs "/bsd.xen" "$W/bins/img-bsd.xen"
extract_ufs "/etc/rc.conf.local" "$W/bins/img-rc.conf.local"
extract_ufs "/etc/pf.conf" "$W/bins/img-pf.conf"
extract_ufs "/etc/ssh/sshd_config" "$W/bins/img-sshd_config"
extract_ufs "/usr/local/sbin/qubes-setup-network" "$W/bins/img-qubes-setup-network"
extract_ufs "/usr/local/lib/qubes-agent/qubesdb.py" "$W/bins/img-qubesdb.py"
extract_ufs "/usr/local/sbin/qubes-xnb-net" "$W/bins/img-qubes-xnb-net"
extract_ufs "/var/syspatch" "$W/bins/img-var-syspatch-dir" || true

echo "=== /var/syspatch fls ==="
fls -o 532544 "$IMG" $(ifind -o 532544 -n "/var/syspatch" "$IMG")

echo "=== SHA256 OF EXTRACTED BINARIES ==="
sha256sum "$W/bins/"img-*

echo "=== UNPACK OFFICIAL SYSPATCHES ==="
for t in "$W/syspatch/"syspatch80-*.tgz; do
  b=$(basename "$t" .tgz)
  mkdir -p "$W/sp-ext/$b"
  tar -xzf "$t" -C "$W/sp-ext/$b"
done
echo "=== COMPARE IMAGE LIBS VS SYSPATCH LIBS ==="
sha256sum "$W/bins/img-libc.so.104.0" "$W/sp-ext/syspatch80-015_libcasr/usr/lib/libc.so.104.0"
sha256sum "$W/bins/img-libz.so.7.2" "$W/sp-ext/syspatch80-011_zlib/usr/lib/libz.so.7.2"
sha256sum "$W/bins/img-libXpm.so.10.0" "$W/sp-ext/syspatch80-007_xlibs/usr/X11R6/lib/libXpm.so.10.0"
sha256sum "$W/bins/img-libX11.so.19.0" "$W/sp-ext/syspatch80-007_xlibs/usr/X11R6/lib/libX11.so.19.0"
sha256sum "$W/bins/img-Xorg" "$W/sp-ext/syspatch80-010_xserver/usr/X11R6/bin/Xorg"
echo "DONE"

