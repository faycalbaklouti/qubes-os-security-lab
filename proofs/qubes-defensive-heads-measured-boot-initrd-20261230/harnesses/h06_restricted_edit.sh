#!/bin/bash
## With CONFIG_RESTRICTED_BOOT=y, the boot confirmation of kexec-select-boot.sh must
## not open the vi editor on the boot entry. Without it the editor still works.
## Loads the real kexec-select-boot.sh as a library (_HEADS_TEST=y), shows the
## real confirmation dialog, answers e, Enter and then y, and uses a vi stub that
## appends init=/bin/sh to the entry.
. "$HARNESS_DIR/lib.sh"
cat > "$WORK/stubs/vi" <<'EOF'
#!/bin/bash
echo "vi $*" >> "$WORK/calls.log"
echo 'Qubes|elf|kernel /vmlinuz|initrd /initrd.img|append quiet init=/bin/sh' > "$1"
EOF
chmod +x "$WORK/stubs/vi"
mkdir -p /boot
echo k > /boot/vmlinuz
echo i > /boot/initrd.img

edit_under() { # edit_under RESTRICTED: the kernel parameters after the dialog
	: > "$WORK/calls.log"
	write_config CONFIG_RESTRICTED_BOOT="$1" CONFIG_TPM=n CONFIG_BASIC=n CONFIG_BRAND_NAME=Heads
	printf 'e\ny' | bash -c '
		_HEADS_TEST=y . /mnt/src/initrd/bin/kexec-select-boot.sh
		bootdir=/boot
		option="Qubes|elf|kernel /vmlinuz|initrd /initrd.img|append quiet"
		parse_option
		confirm_menu_option
		echo "params after the dialog: $params"
	' 2>/dev/null | grep '^params after'
}

r=$(edit_under y); echo "restricted: $r"
if grep -q '^vi ' "$WORK/calls.log"; then fail "vi was opened on the boot entry under Restricted Boot"; else pass "vi was not opened under Restricted Boot"; fi
case "$r" in *init=/bin/sh*) fail "the kernel parameters were changed under Restricted Boot" ;; *) pass "the kernel parameters are the ones of the signed entry" ;; esac

r=$(edit_under n); echo "not restricted: $r"
if grep -q '^vi ' "$WORK/calls.log"; then pass "vi still opens without Restricted Boot"; else fail "vi no longer opens without Restricted Boot"; fi
case "$r" in *init=/bin/sh*) pass "an edit still changes the kernel parameters without Restricted Boot" ;; *) fail "an edit no longer changes the kernel parameters" ;; esac
finish
