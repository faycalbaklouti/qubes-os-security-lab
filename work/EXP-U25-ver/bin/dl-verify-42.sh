#!/bin/bash
# EXP-U25-ver (aws3): fetch and verify the official R4.2.4 ISO against the Qubes Master Signing Key
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver
mkdir -p $W/iso $W/keys $W/logs && cd $W || exit 1
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
[ -f keys/lab_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -C exp-u25-ver-lab -f keys/lab_ed25519
v=4.2.4
for s in .DIGESTS .asc; do curl -sS --retry 3 -o iso/Qubes-R$v-x86_64.iso$s https://ftp.qubes-os.org/iso/Qubes-R$v-x86_64.iso$s; done
[ -s iso/Qubes-R$v-x86_64.iso ] || curl -sS --retry 3 -o iso/Qubes-R$v-x86_64.iso https://mirrors.edge.kernel.org/qubes/iso/Qubes-R$v-x86_64.iso
ls -la iso
for k in qubes-master-signing-key qubes-release-4.2-signing-key; do curl -sS --retry 3 -o keys/$k.asc https://keys.qubes-os.org/keys/$k.asc; done
export GNUPGHOME=$(mktemp -d $W/gnupg.XXXX); chmod 700 "$GNUPGHOME"
gpg -q --import keys/qubes-master-signing-key.asc
FPR=$(gpg --with-colons --fingerprint 'Qubes Master Signing Key' | awk -F: '/^fpr/{print $10; exit}')
echo "master key fingerprint read from the key file: $FPR"
if [ "$FPR" != "427F11FD0FAA4B080123F01CDDFA1A3E36879494" ]; then echo "MASTER_KEY_FPR_MISMATCH"; exit 3; fi
echo "MASTER_KEY_FPR_OK"
echo "$FPR:6:" | gpg -q --import-ownertrust
gpg -q --import keys/qubes-release-4.2-signing-key.asc
gpg --check-trustdb >/dev/null 2>&1
gpg --check-sigs 'Qubes OS Release 4.2 Signing Key' 2>&1 | grep -E '^pub|^uid|sig!|^ +[0-9A-F]{40}'
I=iso/Qubes-R$v-x86_64.iso
echo "--- detached signature"; gpg --verify $I.asc $I 2>&1 | grep -E 'Good signature|BAD|using|WARNING|not certified'
echo "--- signed DIGESTS"; gpg --verify $I.DIGESTS 2>&1 | grep -E 'Good signature|BAD|using'
got=$(sha256sum $I | cut -d' ' -f1)
echo "--- sha256 actual = $got"
if grep -q "$got" $I.DIGESTS; then echo "SHA256_IN_SIGNED_DIGESTS $v"; else echo "SHA256_NOT_IN_DIGESTS $v"; fi
rm -rf "$GNUPGHOME"
echo "## done $(date -u +%FT%TZ)"
