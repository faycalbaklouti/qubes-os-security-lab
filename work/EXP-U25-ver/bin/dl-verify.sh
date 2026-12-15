#!/bin/bash
# EXP-U25-ver: fetch the official ISOs (R4.2.4 from the kernel.org mirror, R4.3.2 copied from another lane's
# verified-by-me copy on this host), then verify both against the Qubes Master Signing Key.
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver
mkdir -p $W/iso $W/keys $W/logs && cd $W || exit 1
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
for v in 4.2.4 4.3.2; do
  for s in .DIGESTS .asc; do
    curl -sS --retry 3 -o iso/Qubes-R$v-x86_64.iso$s https://ftp.qubes-os.org/iso/Qubes-R$v-x86_64.iso$s
  done
done
[ -s iso/Qubes-R4.2.4-x86_64.iso ] || curl -sS --retry 3 -o iso/Qubes-R4.2.4-x86_64.iso https://mirrors.edge.kernel.org/qubes/iso/Qubes-R4.2.4-x86_64.iso &
[ -s iso/Qubes-R4.3.2-x86_64.iso ] || cp /srv/qubes-lab/runs/allgpu/wayland/iso/Qubes-R4.3.2-x86_64.iso iso/Qubes-R4.3.2-x86_64.iso &
wait
ls -la iso
for k in qubes-master-signing-key qubes-release-4.2-signing-key qubes-release-4.3-signing-key; do
  curl -sS --retry 3 -o keys/$k.asc https://keys.qubes-os.org/keys/$k.asc
done
export GNUPGHOME=$(mktemp -d $W/gnupg.XXXX)
chmod 700 "$GNUPGHOME"
gpg -q --import keys/qubes-master-signing-key.asc
FPR=$(gpg --with-colons --fingerprint 'Qubes Master Signing Key' | awk -F: '/^fpr/{print $10; exit}')
echo "master key fingerprint read from the key file: $FPR"
if [ "$FPR" != "427F11FD0FAA4B080123F01CDDFA1A3E36879494" ]; then echo "MASTER_KEY_FPR_MISMATCH"; exit 3; fi
echo "MASTER_KEY_FPR_OK (matches the published 427F 11FD 0FAA 4B08 0123 F01C DDFA 1A3E 3687 9494)"
echo "$FPR:6:" | gpg -q --import-ownertrust
gpg -q --import keys/qubes-release-4.2-signing-key.asc keys/qubes-release-4.3-signing-key.asc
gpg --check-trustdb >/dev/null 2>&1
echo "### release keys and their certification"
gpg --check-sigs 'Qubes OS Release 4.2 Signing Key' 'Qubes OS Release 4.3 Signing Key' 2>&1 | grep -E '^pub|^uid|sig!|^ +[0-9A-F]{40}'
for v in 4.2.4 4.3.2; do
  I=iso/Qubes-R$v-x86_64.iso
  echo "### $I"; ls -l $I
  echo "--- detached signature"; gpg --verify $I.asc $I 2>&1 | grep -E 'Good signature|BAD|using|WARNING|not certified'
  echo "--- signed DIGESTS"; gpg --verify $I.DIGESTS 2>&1 | grep -E 'Good signature|BAD|using'
  got=$(sha256sum $I | cut -d' ' -f1)
  echo "--- sha256 actual = $got"
  if grep -q "$got" $I.DIGESTS; then echo "SHA256_IN_SIGNED_DIGESTS $v"; else echo "SHA256_NOT_IN_DIGESTS $v"; fi
done
rm -rf "$GNUPGHOME"
echo "## done $(date -u +%FT%TZ)"
