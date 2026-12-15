#!/bin/bash
# drop2-01-fetch-and-extract.sh WORKDIR
#
# Downloads the four assets of the release openbsd-drop2 of Nio692001/qubes-bsd-guests, checks the
# release key against the fingerprint the project published, verifies the clear-signed checksum list
# and the package signature, then unpacks the root image and recovers its files with The Sleuth Kit.
# Nothing is mounted, installed or booted. WORKDIR is created if needed; its subdirectories assets/,
# gnupg/, rpmdb/, pkg/, img/ and root/ are removed and made again on every run. Needs about 8 GB.
set -u
WORK=${1:?usage: $0 WORKDIR}
RELEASE=https://github.com/Nio692001/qubes-bsd-guests/releases/download/openbsd-drop2
PACKAGE=qubes-template-openbsd-8-8.0.2-1.noarch.rpm
# Primary fingerprint of the release key as the project posted it on the Qubes forum (14 December 2026)
# and as the drop 1 audit verified it against the project's site.
EXPECTED_FPR=68A2907FEDF3499F11AC01172B878FCC2AE93423

say() { printf '\n### %s\n' "$*"; }
run() { printf '$ %s\n' "$*"; "$@" 2>&1; echo "[rc=$?]"; }

mkdir -p "$WORK" && cd "$WORK" || exit 1
WORK=$(pwd)
for d in assets gnupg rpmdb pkg img root; do rm -rf "$d"; mkdir "$d"; done
chmod 700 gnupg
export GNUPGHOME=$WORK/gnupg

say "download the four release assets"
for f in SHA256SUMS SHA256SUMS.asc RPM-GPG-KEY-qubes-bsd-guests $PACKAGE; do
	printf '$ curl -fsSL -o assets/%s %s/%s\n' "$f" "$RELEASE" "$f"
	curl -fsSL -m 1800 -o "assets/$f" "$RELEASE/$f"; echo "[rc=$?]"
done
cd assets || exit 1
run ls -l SHA256SUMS SHA256SUMS.asc RPM-GPG-KEY-qubes-bsd-guests $PACKAGE
run sha256sum SHA256SUMS SHA256SUMS.asc RPM-GPG-KEY-qubes-bsd-guests $PACKAGE

say "release key: fingerprint against the one the project published"
run gpg --batch --show-keys --with-subkey-fingerprints RPM-GPG-KEY-qubes-bsd-guests
got=$(gpg --batch --show-keys --with-colons RPM-GPG-KEY-qubes-bsd-guests 2>/dev/null | awk -F: '$1 == "fpr" {print $10; exit}')
echo "primary fingerprint in the file: $got"
if [ "$got" = "$EXPECTED_FPR" ]; then echo "RELEASE KEY: fingerprint matches $EXPECTED_FPR"; else echo "RELEASE KEY: FINGERPRINT MISMATCH (expected $EXPECTED_FPR)"; fi
run gpg --batch --quiet --import RPM-GPG-KEY-qubes-bsd-guests

say "checksum list: signature, then the signed text against the plain file"
run gpg --batch --verify SHA256SUMS.asc
if gpg --batch --quiet --decrypt SHA256SUMS.asc 2>/dev/null | cmp -s - SHA256SUMS; then
	echo "CHECKSUM LIST: the signed text equals SHA256SUMS"
else
	echo "CHECKSUM LIST: the signed text DIFFERS from SHA256SUMS"
fi
run cat SHA256SUMS

say "package hash against the checksum list"
run sh -c "grep ' $PACKAGE\$' SHA256SUMS | sha256sum -c -"

say "package signature, with the release key as the only key in an empty RPM database"
run rpmkeys --dbpath "$WORK/rpmdb" --import RPM-GPG-KEY-qubes-bsd-guests
run rpmkeys --dbpath "$WORK/rpmdb" --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -v $PACKAGE

say "package header: name, version, build time, scriptlets, files"
run rpm -qp --nosignature --qf 'NAME=%{NAME}\nVERSION=%{VERSION}\nRELEASE=%{RELEASE}\nBUILDTIME=%{BUILDTIME:date}\nBUILDHOST=%{BUILDHOST}\n' $PACKAGE
printf '$ rpm -qp --nosignature --scripts %s | wc -l\n' $PACKAGE
rpm -qp --nosignature --scripts $PACKAGE 2>/dev/null | wc -l
run rpm -qp --nosignature --qf '[%{FILEMODES:perms} %{FILESIZES} %{FILENAMES}\n]' $PACKAGE

say "unpack the package and put the root image together"
cd "$WORK/pkg" || exit 1
printf '$ rpm2cpio ../assets/%s | cpio -idm --quiet --no-absolute-filenames\n' $PACKAGE
rpm2cpio "../assets/$PACKAGE" | cpio -idm --quiet --no-absolute-filenames; echo "[rc=$?]"
T=var/lib/qubes/vm-templates/openbsd-8
run find "$T" -type f -printf '%s %p\n'
for f in template.conf whitelisted-appmenus.list vm-whitelisted-appmenus.list netvm-whitelisted-appmenus.list; do
	printf -- '--- %s ---\n' "$f"; cat "$T/$f"; echo "--- end ---"
done
printf '$ cat %s/root.img.part.* | tar -xSf - -C ../img\n' "$T"
cat "$T"/root.img.part.* | tar -xSf - -C ../img; echo "[rc=$?]"
rm -f "$T"/root.img.part.*
cd "$WORK" || exit 1
run ls -ls img
IMG=$WORK/img/root.img
run sha256sum "$IMG"

say "partitions and the root file system"
run mmls "$IMG"
LABEL=$(mmls "$IMG" | awk '/OpenBSD \(0xa6\)/ {print $3 + 0; exit}')
echo "OpenBSD slice starts at sector $LABEL"
run mmls -t bsd -o "$LABEL" "$IMG"
ROOTFS=$(mmls -t bsd -o "$LABEL" "$IMG" | awk '/4\.2BSD/ {print $3 + 0; exit}')
echo "root file system starts at sector $ROOTFS"
echo "$ROOTFS" > ROOTFS_OFFSET
printf '$ fsstat -o %s img/root.img | head -12\n' "$ROOTFS"
fsstat -o "$ROOTFS" "$IMG" 2>&1 | head -12

say "file listing and recovery (The Sleuth Kit), without mounting"
printf '$ fls -r -m / -o %s img/root.img > body.txt\n' "$ROOTFS"
fls -r -m / -o "$ROOTFS" "$IMG" > body.txt 2> fls.err; echo "[rc=$?]"
echo "body.txt: $(wc -l < body.txt) entries, fls.err: $(wc -c < fls.err) bytes"
printf '$ tsk_recover -a -o %s img/root.img root > tsk_recover.log\n' "$ROOTFS"
tsk_recover -a -o "$ROOTFS" "$IMG" root > tsk_recover.log 2>&1; echo "[rc=$?]"
tail -1 tsk_recover.log
echo "regular files recovered under root/: $(find root -type f | wc -l)"
echo "DROP2-01-END"
