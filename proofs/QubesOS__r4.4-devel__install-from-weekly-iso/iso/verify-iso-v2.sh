#!/bin/bash
# r44-audit: verify the devel ISO signature and digests with the Qubes OS Weekly Builds Signing Key (fetched from
# keyserver.ubuntu.com; not in qubes-secpack), then print the secpack devel keys for comparison.
set -u
cd /srv/e2e/r44/iso
I=Qubes-devel.202612061907-x86_64.iso
export GNUPGHOME=$(mktemp -d /srv/e2e/r44/gnupg.XXXX)
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
gpg --batch -q --import keys/qubes-master-key.asc keys/qubes-release-devel.asc keys/qubes-weekly-builds-9B7E61D3.asc 2>&1
echo "### keys in this keyring"
gpg --batch --list-keys --with-colons 2>/dev/null | awk -F: '/^pub/{c=$5; d=$6} /^fpr/{f=$10} /^uid/{print f, strftime("%Y-%m-%d", d), $10}'
echo "### $I ($(stat -c %s $I) bytes)"
echo "--- detached signature $I.asc"
gpg --batch --verify $I.asc $I 2>&1
echo "--- signed digests $I.DIGESTS.asc"
gpg --batch --verify $I.DIGESTS.asc $I.DIGESTS 2>&1
echo "--- digests"
want256=$(grep -oE '^[0-9a-f]{64} ' $I.DIGESTS | tr -d ' ')
want512=$(grep -oE '^[0-9a-f]{128} ' $I.DIGESTS | tr -d ' ')
got256=$(sha256sum $I | cut -d' ' -f1); got512=$(sha512sum $I | cut -d' ' -f1)
[ "$want256" = "$got256" ] && echo "SHA256_MATCH $got256" || echo "SHA256_MISMATCH want=$want256 got=$got256"
[ "$want512" = "$got512" ] && echo "SHA512_MATCH" || echo "SHA512_MISMATCH"
echo "--- volume id: $(blkid -o value -s LABEL $I)"
rm -rf "$GNUPGHOME"
