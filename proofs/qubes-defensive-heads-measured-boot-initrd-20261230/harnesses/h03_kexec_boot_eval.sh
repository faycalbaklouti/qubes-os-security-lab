#!/bin/bash
## Values of a boot entry must not run as a command when kexec-boot.sh loads
## the kernel. Runs the real kexec-boot.sh with a kexec stub that records its
## arguments. The entries have $(...) in the kernel parameters, in a module line
## and in the ISO parameters, which Heads builds from the directory name of a
## signed ISO and from the filesystem UUID.
. "$HARNESS_DIR/lib.sh"
write_config CONFIG_TPM=n CONFIG_BASIC=n CONFIG_BRAND_NAME=Heads

mkdir -p /boot
echo k > /boot/vmlinuz
echo i > /boot/initrd.img
echo x > /boot/xen.gz

cat > "$WORK/stubs/kexec" <<'EOF'
#!/bin/bash
echo "kexec call" >> "$WORK/kexec.log"
for a in "$@"; do echo "arg [$a]" >> "$WORK/kexec.log"; done
EOF
printf '#!/bin/bash\nexit 0\n' > "$WORK/stubs/inject_firmware.sh"
printf '#!/bin/bash\nexit 0\n' > "$WORK/stubs/qrenc"
chmod +x "$WORK"/stubs/*

run() { # run ENTRY ADD: the arguments that kexec-boot.sh gave to kexec
	: > "$WORK/kexec.log"
	kexec-boot.sh -b /boot -e "$1" -a "$2" -r "quiet" > "$WORK/boot.out" 2>&1
	cat "$WORK/kexec.log"
}

echo "--- normal entry"
run 'Normal|elf|kernel /vmlinuz|initrd /initrd.img|append root=/dev/sda1 ro quiet' 'x=1' | tee "$WORK/normal.log"
check "the normal entry reaches kexec -l and kexec -e with the same arguments as before" \
	grep -Fxq 'arg [--append=x=1 root=/dev/sda1 ro]' "$WORK/normal.log"
check "the normal entry loads the kernel and the initrd" \
	grep -Fxq 'arg [--initrd=/boot/initrd.img]' "$WORK/normal.log"

echo "--- hostile entries"
run 'Evil|elf|kernel /vmlinuz|initrd /initrd.img|append root=/dev/sda1 $(echo>/tmp/ran_append)' 'x=1' > "$WORK/evil1.log"
run 'Evil|xen|kernel /xen.gz placeholder $(echo>/tmp/ran_kernel_line)|module /vmlinuz root=/dev/x $(echo>/tmp/ran_module)|module /initrd.img' 'x=1' > "$WORK/evil2.log"
run 'Iso|elf|kernel /vmlinuz|initrd /initrd.img|append ro' 'iso-scan/filename=/$(echo>/tmp/ran_iso_path)/Qubes.iso root=live:UUID=$(echo>/tmp/ran_uuid)' > "$WORK/evil3.log"
cat "$WORK/evil1.log" "$WORK/evil2.log" "$WORK/evil3.log"
for c in append kernel_line module iso_path uuid; do
	if [ -e "/tmp/ran_$c" ]; then fail "the $c value ran as a command"; else pass "the $c value did not run"; fi
done
check "the hostile append value reaches kexec unchanged, as data" grep -Fq 'arg [--append=x=1 root=/dev/sda1 $(echo>/tmp/ran_append)]' "$WORK/evil1.log"
check "kexec -e still runs after a hostile entry" grep -Fxq 'kexec call' "$WORK/evil3.log"
finish
