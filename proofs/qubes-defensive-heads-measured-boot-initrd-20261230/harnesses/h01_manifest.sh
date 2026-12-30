#!/bin/bash
## A file below /boot/kexec_x must show up as a change after /boot was signed.
## Runs the real kexec-sign-config.sh to sign /boot, plants /boot/kexec_x/grub.cfg
## without the owner key, then runs the real check_config and verify_checksums.
. "$HARNESS_DIR/lib.sh"
write_config CONFIG_TPM=n CONFIG_BASIC=n CONFIG_BRAND_NAME=Heads
override_hardware_functions
make_owner_key
. /etc/functions.sh

mkdir -p /boot/grub2
echo LEGIT_XEN > /boot/xen.gz
echo LEGIT_KERNEL > /boot/vmlinuz
cat > /boot/grub2/grub.cfg <<'EOF'
menuentry 'Qubes' {
	linux /vmlinuz root=/dev/sda1
}
EOF

kexec-sign-config.sh -p /boot -u > "$WORK/sign.log" 2>&1 || { cat "$WORK/sign.log"; fail "signing /boot with kexec-sign-config.sh"; finish; }
pass "kexec-sign-config.sh signed /boot"

verify() { # the checks that gui-init.sh and kexec-select-boot.sh run on /boot
	check_config /boot >/dev/null 2>&1 || return 2
	TMP_HASH_FILE=/tmp/kexec/kexec_hashes.txt
	TMP_TREE_FILE=/tmp/kexec/kexec_tree.txt
	verify_checksums /boot n
}
verify; rc=$?
[ "$rc" -eq 0 ] && pass "the signed /boot verifies" || fail "the signed /boot does not verify (status $rc)"

## the attacker has the disk but not the owner key
mount -o remount,rw /boot
mkdir /boot/kexec_x
echo EVIL_KERNEL > /boot/kexec_x/vmlinuz
cat > /boot/kexec_x/grub.cfg <<'EOF'
menuentry 'Injected' {
	linux /kexec_x/vmlinuz root=/dev/ram0
}
EOF
verify; rc=$?
if [ "$rc" -eq 1 ]; then pass "/boot/kexec_x/grub.cfg is reported as a change"; elif [ "$rc" -eq 0 ]; then fail "/boot/kexec_x/grub.cfg is not reported, the signed /boot still verifies"; else fail "check_config status $rc"; fi

## the files that kexec.sig covers must still be left out of the manifests
rm -rf /boot/kexec_x
echo x > /boot/kexec_default.1.txt
if (cd /boot && print_tree | tr '\0' '\n' | grep -q kexec_default); then fail "top-level kexec*.txt is listed in the tree"; else pass "top-level kexec*.txt files stay out of the tree"; fi
finish
