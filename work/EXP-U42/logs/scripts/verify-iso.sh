#!/bin/bash
# EXP-U42: verify the official R4.3.2 ISO: Qubes master key -> R4.3 release key -> .asc and signed DIGESTS
set -u
W=/srv/qubes-lab/runs/EXP-U42
cd $W
echo "## host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
mkdir -p keys
curl -sS --retry 3 -fL -o keys/qubes-master-key.asc https://raw.githubusercontent.com/QubesOS/qubes-secpack/master/keys/master-key/qubes-master-key.asc
curl -sS --retry 3 -fL -o keys/qubes-release-4.3-signing-key.asc https://raw.githubusercontent.com/QubesOS/qubes-secpack/master/keys/release-keys/qubes-release-4.3-signing-key.asc
I=iso/Qubes-R4.3.2-x86_64.iso
for s in .DIGESTS .asc; do curl -sS --retry 3 -fL -o $I$s https://ftp.qubes-os.org/iso/Qubes-R4.3.2-x86_64.iso$s; done
export GNUPGHOME=$(mktemp -d $W/gnupg.XXXX)
gpg -q --import keys/qubes-master-key.asc
echo "427F11FD0FAA4B080123F01CDDFA1A3E36879494:6:" | gpg -q --import-ownertrust
gpg -q --import keys/qubes-release-4.3-signing-key.asc
gpg --check-trustdb >/dev/null 2>&1
gpg --list-keys --with-fingerprint 2>/dev/null | grep -E 'pub|uid|^ +[0-9A-F ]{40,}'
gpg --check-sigs 'Qubes OS Release 4.3 Signing Key' 2>&1 | grep -E '^pub|^uid|sig!'
gpg --verify $I.asc $I 2>&1 | grep -E 'Good signature|BAD|Primary key|using|valid'
gpg --verify $I.DIGESTS 2>&1 | grep -E 'Good signature|BAD'
want=$(grep -oE '^[0-9a-f]{64} ' $I.DIGESTS | tr -d ' ' | head -1); got=$(sha256sum $I | cut -d' ' -f1)
echo "DIGESTS=$want"; echo "actual =$got"; [ "$want" = "$got" ] && echo "SHA256_MATCH" || echo "SHA256_MISMATCH"
echo "volume label: $(blkid -o value -s LABEL $I)"
rm -rf "$GNUPGHOME"
echo VERIFY_DONE
