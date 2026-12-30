#!/bin/bash
## Text in a boot config must not run as a command while the config is parsed.
## Runs the real kexec-parse-boot.sh on a GRUB config and on a Syslinux config,
## and the real kexec-parse-bls.sh on a BLS entry with kernelopts in grubenv.
. "$HARNESS_DIR/lib.sh"
write_config CONFIG_TPM=n CONFIG_BASIC=n CONFIG_BRAND_NAME=Heads

mkdir -p /boot/grub /boot/syslinux /boot/loader/entries
echo k > /boot/vmlinuz
echo i > /boot/initrd.img

cat > /boot/grub/grub.cfg <<'EOF'
menuentry 'Legit' {
	linux /vmlinuz root=${root} ro quiet
	initrd /initrd.img
}
menuentry 'Title $(touch /tmp/ran_grub_title)' {
	linux /vmlinuz console=$(touch /tmp/ran_grub_arg)
	initrd /initrd.img
}
EOF
cat > /boot/syslinux/syslinux.cfg <<'EOF'
label inject
	kernel /vmlinuz
	append a"; touch /tmp/ran_syslinux_quote; echo "b
EOF
cat > /boot/loader/entries/x.conf <<'EOF'
title Fedora
linux /vmlinuz
initrd /initrd.img
options $kernelopts
EOF
echo 'kernelopts=root=/dev/sda1 $(touch /tmp/ran_bls_grubenv)' > /boot/loader/grubenv
echo "set default_kernelopts='ro'" > /boot/loader/grub.cfg

kexec-parse-boot.sh /boot /boot/grub/grub.cfg > "$WORK/grub.out" 2>/dev/null
kexec-parse-boot.sh /boot /boot/syslinux/syslinux.cfg > "$WORK/syslinux.out" 2>/dev/null
kexec-parse-bls.sh /boot /boot/loader/grub.cfg /boot/loader/entries > "$WORK/bls.out" 2>/dev/null
echo "--- parser output"; cat "$WORK/grub.out" "$WORK/syslinux.out" "$WORK/bls.out"; echo "---"

for c in grub_title grub_arg syslinux_quote bls_grubenv; do
	if [ -e "/tmp/ran_$c" ]; then fail "text of the $c config ran as a command"; else pass "text of the $c config did not run"; fi
done
check "a normal GRUB entry is parsed with its variable removed" \
	grep -Fxq 'Legit|elf|kernel /vmlinuz|initrd /initrd.img|append root= ro quiet' "$WORK/grub.out"
## strip_grub_variables must not expand globs or take the text for echo options
touch /tmp/globbed_file
. /etc/functions.sh
check "a glob character in an entry is not expanded" \
	test "$(strip_grub_variables 'a|elf|append * ? [a-z] $x')" = 'a|elf|append * ? [a-z]'
check "an entry that looks like echo options is printed as it is" \
	test "$(strip_grub_variables '-n -e')" = '-n -e'
check "a normal BLS entry is parsed" grep -q '^Fedora|elf|kernel /vmlinuz|initrd /initrd.img|append root=/dev/sda1' "$WORK/bls.out"
finish
