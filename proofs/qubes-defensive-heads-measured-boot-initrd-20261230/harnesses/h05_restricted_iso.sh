#!/bin/bash
## With CONFIG_RESTRICTED_BOOT=y, kexec-iso-init.sh must refuse an ISO without a
## signature, and still boot an ISO with a valid signature. Without the restricted
## mode the prompt for an unsigned ISO stays as it was.
## Runs the real kexec-iso-init.sh with stubs for the mount of the ISO, for blkid
## and for the boot menu that follows.
. "$HARNESS_DIR/lib.sh"
make_owner_key
stub_logging mount umount kexec-select-boot.sh
printf '#!/bin/bash\necho "/dev/sdb1: UUID=\\"1111-2222\\" TYPE=\\"ext4\\""\n' > "$WORK/stubs/blkid"
chmod +x "$WORK/stubs/blkid"

## the owner key is the one that signs ISOs, as in a Heads image
mkdir -m 700 /etc/distro
gpg --export > "$WORK/owner.pub"
GNUPGHOME=/etc/distro gpg --batch --quiet --import "$WORK/owner.pub" 2>/dev/null

mkdir -p /media/ISOS
echo ISO_IMAGE > /media/ISOS/unsigned.iso
echo ISO_IMAGE > /media/ISOS/signed.iso
gpg --batch --quiet --yes --detach-sign -o /media/ISOS/signed.iso.sig /media/ISOS/signed.iso

try() { # try ISO RESTRICTED INPUT: 0 when the boot menu was reached
	: > "$WORK/calls.log"
	write_config CONFIG_RESTRICTED_BOOT="$2" CONFIG_TPM=n CONFIG_BASIC=n CONFIG_BRAND_NAME=Heads
	printf '%s' "$3" | kexec-iso-init.sh "/media/ISOS/$1" "ISOS/$1" /dev/sdb1 > "$WORK/iso.out" 2>&1
	grep -q '^kexec-select-boot.sh' "$WORK/calls.log"
}

try unsigned.iso y ys && fail "an ISO without signature reached the boot menu under Restricted Boot" || pass "an ISO without signature is refused under Restricted Boot"
try signed.iso y s && pass "an ISO with a valid signature boots under Restricted Boot" || { cat "$WORK/iso.out"; fail "an ISO with a valid signature was refused under Restricted Boot"; }
try unsigned.iso n ys && pass "an ISO without signature still reaches the prompt and the boot menu without Restricted Boot" || { cat "$WORK/iso.out"; fail "an ISO without signature no longer boots without Restricted Boot"; }
finish
