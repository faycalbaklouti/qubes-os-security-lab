#!/bin/bash
set -u
D=/srv/lanes/EXP-U66/work/drop2-release
SRC=/srv/lanes/EXP-U66/work/qubes-bsd-guests
FPR=68A2907FEDF3499F11AC01172B878FCC2AE93423
REL=https://github.com/Nio692001/qubes-bsd-guests/releases/download/openbsd-drop2
SITE=https://nio692001.github.io/qubes-bsd-guests
RPM=qubes-template-openbsd-8-8.0.2-1.noarch.rpm
T=$(mktemp -d /srv/lanes/EXP-U66/work/vtmp.XXXXXX); trap 'rm -rf "$T"' EXIT
export GNUPGHOME=$T/gnupg; mkdir -m 700 "$GNUPGHOME"
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" 2>&1; echo "[rc=$?]"; }
cd "$D" || exit 1
say "tools and host"
hostname; cat /proc/sys/kernel/random/boot_id; date -u
run gpg --version
run rpm --version
say "release assets (from $REL)"
run sha256sum SHA256SUMS SHA256SUMS.asc RPM-GPG-KEY-qubes-bsd-guests $RPM
say "site files from $SITE"
for f in RPM-GPG-KEY-qubes-bsd-guests qubes-bsd-guests.repo templates/r4.3/SHA256SUMS templates/r4.3/SHA256SUMS.asc templates/r4.3/repodata/repomd.xml templates/r4.3/repodata/repomd.xml.asc; do
    mkdir -p "$T/site/$(dirname $f)"; curl -sSf -m 60 -o "$T/site/$f" "$SITE/$f" || echo "fetch failed: $f"
done
run sha256sum "$T/site/RPM-GPG-KEY-qubes-bsd-guests" "$T/site/qubes-bsd-guests.repo" "$T/site/templates/r4.3/SHA256SUMS" "$T/site/templates/r4.3/repodata/repomd.xml"
run cmp RPM-GPG-KEY-qubes-bsd-guests "$T/site/RPM-GPG-KEY-qubes-bsd-guests"
run cmp RPM-GPG-KEY-qubes-bsd-guests "$SRC/dom0/RPM-GPG-KEY-qubes-bsd-guests"
run cmp SHA256SUMS "$T/site/templates/r4.3/SHA256SUMS"
run cmp "$T/site/qubes-bsd-guests.repo" "$SRC/dom0/qubes-bsd-guests.repo"
run cat "$T/site/qubes-bsd-guests.repo"
say "fingerprint of the release key (expected primary $FPR)"
run gpg --batch --show-keys --with-subkey-fingerprints RPM-GPG-KEY-qubes-bsd-guests
gpg --batch --show-keys --with-colons RPM-GPG-KEY-qubes-bsd-guests | awk -F: '/^fpr/{print $10; exit}' | grep -qx "$FPR" && echo "PRIMARY FINGERPRINT MATCHES" || echo "PRIMARY FINGERPRINT DOES NOT MATCH"
gpg --batch --quiet --import RPM-GPG-KEY-qubes-bsd-guests
say "SHA256SUMS.asc verification"
run gpg --batch --verify SHA256SUMS.asc
gpg --batch --quiet --decrypt SHA256SUMS.asc 2>/dev/null | cmp - SHA256SUMS && echo "signed text equals SHA256SUMS"
run cat SHA256SUMS
say "package hash against signed SHA256SUMS"
grep " $RPM\$" SHA256SUMS | sha256sum -c -
say "repomd.xml signature and hash"
run gpg --batch --verify "$T/site/templates/r4.3/repodata/repomd.xml.asc" "$T/site/templates/r4.3/repodata/repomd.xml"
echo "$(grep ' repodata/repomd.xml$' SHA256SUMS | cut -d' ' -f1)  $T/site/templates/r4.3/repodata/repomd.xml" | sha256sum -c -
say "repodata primary/filelists/other hashes against repomd.xml"
python3 - "$T/site/templates/r4.3/repodata/repomd.xml" "$SITE/templates/r4.3" "$T/site" <<'PY'
import sys, xml.etree.ElementTree as ET, urllib.request, hashlib, os, subprocess
repomd, base, outdir = sys.argv[1], sys.argv[2], sys.argv[3]
ns = {"r": "http://linux.repo.org/metadata/repo"}
tree = ET.parse(repomd)
root = tree.getroot()
for data in root:
    if not data.tag.endswith("data"): continue
    dtype = data.attrib.get("type")
    loc = None; csum = None
    for ch in data:
        if ch.tag.endswith("location"): loc = ch.attrib.get("href")
        if ch.tag.endswith("checksum"): csum = ch.text.strip()
    if loc and csum:
        url = f"{base}/{loc}"
        b = urllib.request.urlopen(url, timeout=30).read()
        got = hashlib.sha256(b).hexdigest()
        print(f"repodata {dtype}: {loc} match={got == csum} ({got[:16]}...)")
        if dtype == "primary":
            p = os.path.join(outdir, "primary.xml.zst")
            open(p, "wb").write(b)
            xml_txt = subprocess.check_output(["zstd", "-dc", p], text=True)
            print("PRIMARY XML:\n" + xml_txt)
PY
say "package signature with only the release key in an empty RPM database"
mkdir "$T/db"; rpmkeys --dbpath="$T/db" --import RPM-GPG-KEY-qubes-bsd-guests
run rpmkeys --dbpath="$T/db" --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -v $RPM
say "same check with no key (must fail)"
mkdir "$T/db0"
run rpmkeys --dbpath="$T/db0" --define '_pkgverify_level all' --define '_pkgverify_flags 0x0' --checksig -v $RPM
say "package header, scriptlets, triggers, dependencies"
run rpm -qp --nosignature --qf 'NAME=%{NAME}\nVERSION=%{VERSION}\nRELEASE=%{RELEASE}\nARCH=%{ARCH}\nBUILDTIME=%{BUILDTIME:date}\nBUILDHOST=%{BUILDHOST}\nRPMVERSION=%{RPMVERSION}\nLICENSE=%{LICENSE}\nPAYLOAD=%{PAYLOADCOMPRESSOR}/%{PAYLOADFORMAT}\nSIGNATURE=%{DSAHEADER:pgpsig}\nPREIN=[%{PREIN}]\nPOSTIN=[%{POSTIN}]\nPREUN=[%{PREUN}]\nPOSTUN=[%{POSTUN}]\nPRETRANS=[%{PRETRANS}]\nPOSTTRANS=[%{POSTTRANS}]\nVERIFYSCRIPT=[%{VERIFYSCRIPT}]\nTRIGGERSCRIPTS=[%{TRIGGERSCRIPTS}]\nFILETRIGGERSCRIPTS=[%{FILETRIGGERSCRIPTS}]\nTRANSFILETRIGGERSCRIPTS=[%{TRANSFILETRIGGERSCRIPTS}]\n' $RPM
run rpm -qp --nosignature --scripts $RPM
run rpm -qp --nosignature --triggers $RPM
run rpm -qp --nosignature --requires $RPM
run rpm -qp --nosignature --provides $RPM
say "every file in package"
run rpm -qp --nosignature --qf '[%{FILEMODES:perms} %{FILEUSERNAME}:%{FILEGROUPNAME} %{FILESIZES} link=[%{FILELINKTOS}] caps=[%{FILECAPS}] %{FILENAMES}\n]' $RPM
say "names in payload cpio"
rpm2cpio $RPM | cpio -itv 2>&1
say "extract package contents and root.img"
OUT=/srv/lanes/EXP-U66/work/drop2-extracted
rm -rf "$OUT"; mkdir -p "$OUT/rpm" "$OUT/ufs"
(cd "$OUT/rpm" && rpm2cpio "$D/$RPM" | cpio -idm --quiet --no-absolute-filenames)
P="$OUT/rpm/var/lib/qubes/vm-templates/openbsd-8"
for f in template.conf whitelisted-appmenus.list vm-whitelisted-appmenus.list netvm-whitelisted-appmenus.list; do
    echo "--- $f ($(stat -c %s "$P/$f") bytes)"
    cat "$P/$f"
done
echo "Assembling root.img..."
cat "$P"/root.img.part.* | tar -xSf - -C "$OUT"
ls -lh "$OUT/root.img"
sha256sum "$OUT/root.img"
mmls "$OUT/root.img"
OFF=$(mmls "$OUT/root.img" | awk '/OpenBSD/{print $3; exit}')
echo "OpenBSD partition offset: $OFF"
mmls -t bsd -o "$OFF" "$OUT/root.img"
ROOT_OFF=$(mmls -t bsd -o "$OFF" "$OUT/root.img" | awk '/4\.2BSD/{print $3; exit}')
echo "4.2BSD root offset: $ROOT_OFF"
fls -r -m / -o "$ROOT_OFF" "$OUT/root.img" > "$OUT/fls.body"
tsk_recover -a -o "$ROOT_OFF" "$OUT/root.img" "$OUT/ufs" > "$OUT/tsk_recover.log" 2>&1
echo "tsk_recover tail:"
tail -n 10 "$OUT/tsk_recover.log"
echo "VERIFY_AND_EXTRACT_DONE ROOT_OFF=$ROOT_OFF"
