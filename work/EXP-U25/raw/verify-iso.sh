#!/bin/bash
# EXP-U25: verify both official ISOs with the Qubes master key -> release keys (qubes-secpack 61a418d)
set -u
cd /srv/qubes-lab/runs/EXP-U25
export GNUPGHOME=$(mktemp -d /srv/qubes-lab/runs/EXP-U25/gnupg.XXXX)
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
gpg -q --import keys/master-key/qubes-master-key.asc
echo "427F11FD0FAA4B080123F01CDDFA1A3E36879494:6:" | gpg -q --import-ownertrust
gpg -q --import keys/release-keys/qubes-release-4.2-signing-key.asc keys/release-keys/qubes-release-4.3-signing-key.asc
gpg --check-trustdb >/dev/null 2>&1
echo "### keys"; gpg --list-keys --with-fingerprint 2>/dev/null | grep -E 'pub|uid|^ +[0-9A-F ]{40,}' 
echo "### release key certification by the master key"; gpg --check-sigs 'Qubes OS Release 4.2 Signing Key' 'Qubes OS Release 4.3 Signing Key' 2>&1 | grep -E '^pub|^uid|sig!' 
for v in ${@:-4.3.2 4.2.4}; do
  I=iso/Qubes-R$v-x86_64.iso
  echo "### $I"; ls -l $I
  echo "--- detached signature (.asc)"; gpg --verify $I.asc $I 2>&1 | grep -E 'Good signature|BAD|Primary key|using|valid'
  echo "--- signed DIGESTS"; gpg --verify $I.DIGESTS 2>&1 | grep -E 'Good signature|BAD'
  want=$(grep -oE '^[0-9a-f]{64} ' $I.DIGESTS | tr -d ' ' | head -1)
  got=$(sha256sum $I | cut -d' ' -f1)
  echo "--- sha256 DIGESTS=$want"; echo "--- sha256 actual =$got"; [ "$want" = "$got" ] && echo "SHA256_MATCH $v" || echo "SHA256_MISMATCH $v"
  echo "--- volume id: $(isoinfo -d -i $I 2>/dev/null | grep -i 'Volume id' || blkid -o value -s LABEL $I)"
done
rm -rf "$GNUPGHOME"
