#!/bin/bash
# Verify a Qubes ISO in iso/ against the Qubes Master Signing Key: verify-iso.sh <version> <release key, e.g. 4.3>
set -u
W=/lab
cd $W || exit 1
v=$1; rk=$2; I=iso/Qubes-R$v-x86_64.iso
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
for s in .DIGESTS .asc; do curl -sS --http1.1 --retry 3 -o $I$s https://ftp.qubes-os.org/iso/Qubes-R$v-x86_64.iso$s; done
for k in qubes-master-signing-key qubes-release-$rk-signing-key; do curl -sS --http1.1 --retry 3 -o keys/$k.asc https://keys.qubes-os.org/keys/$k.asc; done
ls -la $I $I.DIGESTS $I.asc
export GNUPGHOME=$(mktemp -d $W/gnupg.XXXX); chmod 700 "$GNUPGHOME"
gpg -q --import keys/qubes-master-signing-key.asc
FPR=$(gpg --with-colons --fingerprint 'Qubes Master Signing Key' | awk -F: '/^fpr/{print $10; exit}')
echo "master key fingerprint read from the key file: $FPR"
if [ "$FPR" != "427F11FD0FAA4B080123F01CDDFA1A3E36879494" ]; then echo "MASTER_KEY_FPR_MISMATCH"; exit 3; fi
echo "MASTER_KEY_FPR_OK"
echo "$FPR:6:" | gpg -q --import-ownertrust
gpg -q --import keys/qubes-release-$rk-signing-key.asc
gpg --check-trustdb >/dev/null 2>&1
gpg --check-sigs "Qubes OS Release $rk Signing Key" 2>&1 | grep -E '^pub|^uid|sig!|^ +[0-9A-F]{40}'
echo "--- detached signature"; gpg --verify $I.asc $I 2>&1 | grep -E 'Good signature|BAD|using|WARNING|not certified'
echo "--- signed DIGESTS"; gpg --verify $I.DIGESTS 2>&1 | grep -E 'Good signature|BAD|using'
got=$(sha256sum $I | cut -d' ' -f1)
echo "--- sha256 actual = $got"
if grep -q "$got" $I.DIGESTS; then echo "SHA256_IN_SIGNED_DIGESTS $v"; else echo "SHA256_NOT_IN_DIGESTS $v"; fi
rm -rf "$GNUPGHOME"
echo "## done $(date -u +%FT%TZ)"
