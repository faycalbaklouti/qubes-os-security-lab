#!/bin/bash
# Usage: verify-release.sh DIR   (DIR holds the four release assets; the site files are fetched here)
set -u
D=${1:?dir with the release assets}
FPR=68A2907FEDF3499F11AC01172B878FCC2AE93423
REL=https://github.com/Nio692001/qubes-bsd-guests/releases/download/openbsd-drop1
SITE=https://nio692001.github.io/qubes-bsd-guests
RPM=qubes-template-openbsd-8-8.0.1-1.noarch.rpm
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export GNUPGHOME=$T/gnupg; mkdir -m 700 "$GNUPGHOME"
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" 2>&1; echo "[rc=$?]"; }
cd "$D" || exit 1
say "tools"
run gpg --version
run rpm --version
say "release assets (from $REL)"
run sha256sum SHA256SUMS SHA256SUMS.asc RPM-GPG-KEY-qubes-bsd-guests $RPM
say "the same key and the repository file on the project site"
for f in RPM-GPG-KEY-qubes-bsd-guests qubes-bsd-guests.repo templates/r4.3/repodata/repomd.xml templates/r4.3/repodata/repomd.xml.asc; do
	mkdir -p "$T/site/$(dirname $f)"; curl -sSf -m 60 -o "$T/site/$f" "$SITE/$f" || echo "fetch failed: $f"
done
run sha256sum "$T/site/RPM-GPG-KEY-qubes-bsd-guests" "$T/site/qubes-bsd-guests.repo" "$T/site/templates/r4.3/repodata/repomd.xml"
run cmp RPM-GPG-KEY-qubes-bsd-guests "$T/site/RPM-GPG-KEY-qubes-bsd-guests"
run cat "$T/site/qubes-bsd-guests.repo"
say "fingerprint of the release key (expected primary $FPR)"
run gpg --batch --show-keys --with-subkey-fingerprints RPM-GPG-KEY-qubes-bsd-guests
gpg --batch --show-keys --with-colons RPM-GPG-KEY-qubes-bsd-guests | awk -F: '/^fpr/{print $10; exit}' | grep -qx "$FPR" && echo "PRIMARY FINGERPRINT MATCHES" || echo "PRIMARY FINGERPRINT DOES NOT MATCH"
gpg --batch --quiet --import RPM-GPG-KEY-qubes-bsd-guests
say "SHA256SUMS.asc (clear-signed) and its text against SHA256SUMS"
run gpg --batch --verify SHA256SUMS.asc
gpg --batch --quiet --decrypt SHA256SUMS.asc 2>/dev/null | cmp - SHA256SUMS && echo "signed text equals SHA256SUMS"
run cat SHA256SUMS
say "package hash against the signed list"
grep " $RPM\$" SHA256SUMS | sha256sum -c -
say "repository metadata: signature, and hash against the signed list"
run gpg --batch --verify "$T/site/templates/r4.3/repodata/repomd.xml.asc" "$T/site/templates/r4.3/repodata/repomd.xml"
echo "$(grep ' repodata/repomd.xml$' SHA256SUMS | cut -d' ' -f1)  $T/site/templates/r4.3/repodata/repomd.xml" | sha256sum -c -
say "package signature with only the release key in an empty RPM database"
mkdir "$T/db"; rpmkeys --dbpath="$T/db" --import RPM-GPG-KEY-qubes-bsd-guests
run rpmkeys --dbpath="$T/db" --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -v $RPM
say "the same check with no key (must fail)"
mkdir "$T/db0"
run rpmkeys --dbpath="$T/db0" --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -v $RPM
say "package header, scriptlets, triggers, dependencies"
run rpm -qp --nosignature --qf 'NAME=%{NAME}\nVERSION=%{VERSION}\nRELEASE=%{RELEASE}\nARCH=%{ARCH}\nBUILDTIME=%{BUILDTIME:date}\nBUILDHOST=%{BUILDHOST}\nRPMVERSION=%{RPMVERSION}\nLICENSE=%{LICENSE}\nPAYLOAD=%{PAYLOADCOMPRESSOR}/%{PAYLOADFORMAT}\nSIGNATURE=%{DSAHEADER:pgpsig}\nPREIN=[%{PREIN}]\nPOSTIN=[%{POSTIN}]\nPREUN=[%{PREUN}]\nPOSTUN=[%{POSTUN}]\nPRETRANS=[%{PRETRANS}]\nPOSTTRANS=[%{POSTTRANS}]\nVERIFYSCRIPT=[%{VERIFYSCRIPT}]\nTRIGGERSCRIPTS=[%{TRIGGERSCRIPTS}]\nFILETRIGGERSCRIPTS=[%{FILETRIGGERSCRIPTS}]\nTRANSFILETRIGGERSCRIPTS=[%{TRANSFILETRIGGERSCRIPTS}]\n' $RPM
run rpm -qp --nosignature --scripts $RPM
run rpm -qp --nosignature --triggers $RPM
run rpm -qp --nosignature --requires $RPM
run rpm -qp --nosignature --provides $RPM
say "every file in the package: mode, owner, size, link target, name"
run rpm -qp --nosignature --qf '[%{FILEMODES:perms} %{FILEUSERNAME}:%{FILEGROUPNAME} %{FILESIZES} link=[%{FILELINKTOS}] caps=[%{FILECAPS}] %{FILENAMES}\n]' $RPM
say "names as stored in the payload"
echo "\$ rpm2cpio $RPM | cpio -itv"; rpm2cpio $RPM | cpio -itv 2>&1
say "small files of the package"
mkdir "$T/x"; (cd "$T/x" && rpm2cpio "$D/$RPM" | cpio -idm --quiet --no-absolute-filenames './var/lib/qubes/vm-templates/openbsd-8/template.conf' './var/lib/qubes/vm-templates/openbsd-8/*appmenus.list' './var/lib/qubes/vm-templates/openbsd-8/root.img.part.00' 2>&1)
P=$T/x/var/lib/qubes/vm-templates/openbsd-8
for f in template.conf whitelisted-appmenus.list vm-whitelisted-appmenus.list netvm-whitelisted-appmenus.list; do echo "--- $f ($(stat -c %s $P/$f) bytes)"; cat "$P/$f"; done
say "first tar header of the root image parts"
echo "\$ tar tvf root.img.part.00 (first member)"; tar tvf "$P/root.img.part.00" 2>/dev/null | head -1
echo "VERIFY-RELEASE-END"
