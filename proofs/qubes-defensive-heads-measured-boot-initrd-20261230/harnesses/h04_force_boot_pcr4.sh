#!/bin/bash
## A forced boot (kexec-select-boot.sh -f, "Ignore tampering and force a boot")
## must extend TPM PCR4 before it hands over to the OS kernel, so that the
## kernel cannot unseal the TOTP and HOTP secret.
## Runs the real kexec-select-boot.sh and kexec-boot.sh with stubs for tpmr.sh and
## kexec that log their calls in order.
. "$HARNESS_DIR/lib.sh"
write_config CONFIG_TPM=y CONFIG_BASIC=n CONFIG_BRAND_NAME=Heads
stub_logging tpmr.sh kexec
printf '#!/bin/bash\nexit 0\n' > "$WORK/stubs/inject_firmware.sh"
printf '#!/bin/bash\nexit 0\n' > "$WORK/stubs/qrenc"
chmod +x "$WORK"/stubs/*

mkdir -p /boot/grub
echo k > /boot/vmlinuz
echo i > /boot/initrd.img
cat > /boot/grub/grub.cfg <<'EOF'
menuentry 'Untrusted Linux' {
	linux /vmlinuz root=/dev/sda1
	initrd /initrd.img
}
EOF

boot() { # boot LABEL ARGS...: run kexec-select-boot.sh and judge the call order
	local label="$1"; shift
	: > "$WORK/calls.log"
	printf '1\na\n' | kexec-select-boot.sh -m -b /boot -c grub.cfg "$@" > "$WORK/select.out" 2>&1
	echo "--- calls of $label"; cat "$WORK/calls.log"
	grep -q '^kexec -e' "$WORK/calls.log" || { fail "$label did not reach kexec -e"; return; }
	if awk '/^tpmr.sh extend -ix 4/ {seen=1} /^kexec -e/ {exit !seen}' "$WORK/calls.log"; then
		pass "$label extends PCR4 before kexec -e"
	else
		fail "$label reaches kexec -e with PCR4 not extended"
	fi
}

boot "the normal boot" 
boot "the forced boot" -f

## with a Disk Unlock Key configured, kexec-insert-key.sh is skipped by -f
echo '/dev/sda2 0000' > /boot/kexec_key_devices.txt
boot "the forced boot with a Disk Unlock Key" -f
finish
