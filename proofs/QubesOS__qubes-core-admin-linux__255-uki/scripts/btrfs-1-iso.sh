#!/bin/bash
# REV-255-UKI Btrfs track, step 1: fetch and verify the official Qubes R4.3.2 ISO
set -u
B=/srv/qubes-lab/runs/REV-255-UKI/btrfs
mkdir -p $B/iso $B/keys/master-key $B/keys/release-keys
cd $B
echo "## where: host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
curl -sS --retry 3 -fL -o keys/master-key/qubes-master-key.asc https://raw.githubusercontent.com/QubesOS/qubes-secpack/master/keys/master-key/qubes-master-key.asc
curl -sS --retry 3 -fL -o keys/release-keys/qubes-release-4.3-signing-key.asc https://raw.githubusercontent.com/QubesOS/qubes-secpack/master/keys/release-keys/qubes-release-4.3-signing-key.asc
cd iso
for s in .DIGESTS .asc; do curl -sS --retry 3 -fL -o Qubes-R4.3.2-x86_64.iso$s https://ftp.qubes-os.org/iso/Qubes-R4.3.2-x86_64.iso$s; done
[ -s Qubes-R4.3.2-x86_64.iso ] || curl -sS --retry 3 -fL -o Qubes-R4.3.2-x86_64.iso https://ftp.qubes-os.org/iso/Qubes-R4.3.2-x86_64.iso
ls -la
cd $B
export GNUPGHOME=$(mktemp -d $B/gnupg.XXXX)
gpg -q --import keys/master-key/qubes-master-key.asc
echo "427F11FD0FAA4B080123F01CDDFA1A3E36879494:6:" | gpg -q --import-ownertrust
gpg -q --import keys/release-keys/qubes-release-4.3-signing-key.asc
gpg --check-trustdb >/dev/null 2>&1
gpg --list-keys --with-fingerprint 2>/dev/null | grep -E 'pub|uid|^ +[0-9A-F ]{40,}'
gpg --check-sigs 'Qubes OS Release 4.3 Signing Key' 2>&1 | grep -E '^pub|^uid|sig!'
I=iso/Qubes-R4.3.2-x86_64.iso
gpg --verify $I.asc $I 2>&1 | grep -E 'Good signature|BAD|Primary key|using|valid'
gpg --verify $I.DIGESTS 2>&1 | grep -E 'Good signature|BAD'
want=$(grep -oE '^[0-9a-f]{64} ' $I.DIGESTS | tr -d ' ' | head -1); got=$(sha256sum $I | cut -d' ' -f1)
echo "DIGESTS=$want"; echo "actual =$got"; [ "$want" = "$got" ] && echo "SHA256_MATCH" || echo "SHA256_MISMATCH"
rm -rf "$GNUPGHOME"
echo ISO_STEP_DONE
