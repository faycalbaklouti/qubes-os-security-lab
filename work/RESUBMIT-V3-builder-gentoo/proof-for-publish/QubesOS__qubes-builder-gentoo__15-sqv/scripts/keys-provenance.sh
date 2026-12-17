#!/bin/bash
# Where the new key file comes from and how it was checked: Gentoo's distfile
# for sec-keys/openpgp-keys-gentoo-release-20260125 from two Gentoo hosts,
# checked against the hashes in the Gentoo repository's Manifest, then each
# key compared with Gentoo's published list and with keyserver.ubuntu.com.
# usage: keys-provenance.sh <work dir> <Manifest DIST line file>
set -u
D=$1
MANIFEST_LINE=$(cat "$2")
cd "$D"
echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "### Manifest line (sec-keys/openpgp-keys-gentoo-release, Gentoo repository snapshot of $(cat "$D/manifest-timestamp.txt"))"
echo "$MANIFEST_LINE"
want_sha512=$(echo "$MANIFEST_LINE" | awk '{for (i = 1; i < NF; i++) if ($i == "SHA512") print $(i + 1)}')
for url in https://distfiles.gentoo.org/distfiles/37/gentoo-release.asc.20260125.gz \
           https://dev.gentoo.org/~sam/dist/sec-keys/openpgp-keys-gentoo-release/gentoo-release.asc.20260125.gz; do
    curl -s -f -o dl.gz "$url"
    got=$(sha512sum dl.gz | cut -d' ' -f1)
    if [ "$got" = "$want_sha512" ]; then echo "### $url: SHA512 matches the Manifest"; else echo "### $url: SHA512 MISMATCH ($got)"; fi
done
gunzip -c dl.gz > gentoo-release.asc.20260125
echo "### sha256 of the unpacked file: $(sha256sum gentoo-release.asc.20260125 | cut -d' ' -f1)"
export GNUPGHOME=$(mktemp -d)
echo "### keys in the file (gpg --show-keys)"
gpg --show-keys --with-subkey-fingerprints gentoo-release.asc.20260125 2>/dev/null
echo "### Gentoo's list at https://www.gentoo.org/downloads/signatures/ (fingerprint | package | description | created | expiry)"
curl -s -f https://www.gentoo.org/downloads/signatures/ | python3 -c '
import html, re, sys
for row in re.findall(r"<tr>(.*?)</tr>", sys.stdin.read(), flags=re.S):
    cells = [" ".join(html.unescape(re.sub(r"<[^>]+>", "", c)).split()) for c in re.findall(r"<td[^>]*>(.*?)</td>", row, flags=re.S)]
    if cells and "openpgp-keys-gentoo-release" in cells[1]:
        print(" | ".join(cells))
'
echo "### the same keys on keyserver.ubuntu.com, fetched by fingerprint"
for fpr in 13EBBDBEDE7A12775DFDB1BABB572E0E2D182910 DCD05B71EAB94199527F44ACDB6B8C1F96D8BF6D EF9538C9E8E64311A52CDEDFA13D0EF1914E7A72 D99EAC7379A850BCE47DA5F29E6438C817072058; do
    curl -s -f -o "ks-$fpr.asc" "https://keyserver.ubuntu.com/pks/lookup?op=get&options=mr&search=0x$fpr"
    ks=$(gpg --show-keys --with-colons "ks-$fpr.asc" 2>/dev/null | awk -F: '$1 == "pub" {e = $7} $1 == "fpr" && !done {print $10, (e ? strftime("%Y-%m-%d", e, 1) : "never"); done = 1}')
    file=$(gpg --show-keys --with-colons gentoo-release.asc.20260125 2>/dev/null | awk -F: -v f="$fpr" '$1 == "pub" {e = $7} $1 == "fpr" && $10 == f {print $10, (e ? strftime("%Y-%m-%d", e, 1) : "never"); exit}')
    echo "keyserver: $ks | file: $file"
done
rm -rf "$GNUPGHOME"
