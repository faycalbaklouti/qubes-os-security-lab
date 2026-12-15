#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U42/scratch
VM=$W/vm
L=$W/logs
stop_vm() {
  if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then
    python3 "$W/bin/u42-qmp.py" "$VM/qmp.sock" quit >/dev/null 2>&1 || kill "$(cat "$VM/qemu.pid")" 2>/dev/null || true
    for _ in $(seq 1 20); do kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null || break; sleep 1; done
  fi
}
wait_off() {
  for _ in $(seq 1 60); do kill -0 "$(cat "$VM/qemu.pid" 2>/dev/null || echo 999999)" 2>/dev/null || break; sleep 1; done
  stop_vm
}
grab_screen() {
  local base="$1"
  python3 "$W/bin/u42-qmp.py" "$VM/qmp.sock" screendump "$L/${base}.ppm" >/dev/null 2>&1 || true
  python3 -c "from PIL import Image; Image.open('$L/${base}.ppm').save('$L/${base}.png')" 2>/dev/null || true
}

echo "=== 16: BUILD REAL UNIFIED IMAGES INSIDE UPDATED R4.3.2 DOM0 ==="
stop_vm
cp "$VM/u42-updated.qcow2" "$VM/u42.qcow2"
cp "$VM/OVMF_VARS_4M.updated.fd" "$VM/OVMF_VARS_4M.fd"
rm -f "$W/build/uki-xfer.img"
dd if=/dev/zero of="$W/build/uki-xfer.img" bs=1M count=320 status=none
mke2fs -q -t ext4 -O ^metadata_csum_seed,^orphan_file -L U42_UKI "$W/build/uki-xfer.img"
M=$(mktemp -d)
sudo mount "$W/build/uki-xfer.img" "$M"
sudo cp "$W/bin/25_unified_xen_linux" "$M/25_unified_xen_linux"
sudo umount "$M"; rmdir "$M"

WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/build/uki-xfer.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "UKI_BUILD_BOOT_RC=$?"
python3 "$W/bin/u42-d0.py" "$VM" 300 - <<'DOM0'
set -eu
trap 'umount /mnt/uki 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
mkdir -p /mnt/uki /root/u42-uki
mount LABEL=U42_UKI /mnt/uki
KVER=6.18.66-2.qubes.fc41.x86_64
printf '[global]\n' > /root/u42-uki/empty.cfg
cat > /root/u42-uki/full.cfg <<EOF
[global]
default=qubes

[qubes]
options=console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
kernel=placeholder root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
EOF
echo "=== Running shipped /usr/lib/qubes/uki-generate (empty [global] config) ==="
/usr/lib/qubes/uki-generate /boot/efi/EFI/qubes/xen-4.19.6.efi /root/u42-uki/empty.cfg "/boot/vmlinuz-$KVER" "/boot/initramfs-$KVER.img" /mnt/uki/uki-empty-unsigned.efi
echo "=== Running shipped /usr/lib/qubes/uki-generate (embedded full config for standalone boot.img) ==="
/usr/lib/qubes/uki-generate /boot/efi/EFI/qubes/xen-4.19.6.efi /root/u42-uki/full.cfg "/boot/vmlinuz-$KVER" "/boot/initramfs-$KVER.img" /mnt/uki/uki-full-unsigned.efi
ls -lh /mnt/uki/*.efi
sha256sum /mnt/uki/*.efi
echo "=== Testing 25_unified_xen_linux (72758f9) with grub2-mkconfig ==="
install -m 0755 /mnt/uki/25_unified_xen_linux /etc/grub.d/25_unified_xen_linux
cp /mnt/uki/uki-empty-unsigned.efi /boot/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi
grub2-mkconfig -o /boot/grub2/grub.cfg
echo "=== Generated UKI menuentry in /boot/grub2/grub.cfg ==="
grep -n -A 18 "uki-xen-gnulinux-simple" /boot/grub2/grub.cfg
cp /boot/grub2/grub.cfg /mnt/uki/grub.cfg.stock25
grub2-reboot 'uki-xen-gnulinux-simple-/dev/mapper/qubes_dom0-root'
grub2-editenv list
DOM0
wait_off

echo "=== Signing UKIs on aws with OVMF snakeoil key, running pecheck, and testing generate-boot-img.sh ==="
mkdir -p "$W/uki"
M=$(mktemp -d)
sudo mount -o ro "$W/build/uki-xfer.img" "$M"
cp "$M/uki-empty-unsigned.efi" "$M/uki-full-unsigned.efi" "$M/grub.cfg.stock25" "$W/uki/"
sudo umount "$M"; rmdir "$M"
openssl pkey -in /usr/share/ovmf/PkKek-1-snakeoil.key -passin pass:snakeoil -out "$W/uki/snakeoil.key"
sbsign --key "$W/uki/snakeoil.key" --cert /usr/share/ovmf/PkKek-1-snakeoil.pem --output "$W/uki/uki-empty-signed.efi" "$W/uki/uki-empty-unsigned.efi"
sbsign --key "$W/uki/snakeoil.key" --cert /usr/share/ovmf/PkKek-1-snakeoil.pem --output "$W/uki/uki-full-signed.efi" "$W/uki/uki-full-unsigned.efi"
sbverify --cert /usr/share/ovmf/PkKek-1-snakeoil.pem "$W/uki/uki-empty-signed.efi"
sbverify --cert /usr/share/ovmf/PkKek-1-snakeoil.pem "$W/uki/uki-full-signed.efi"
echo "=== pecheck (stock fce643c) on real R4.3.2 UKI ==="
"$W/bin/pecheck" "$W/uki/uki-empty-unsigned.efi" 2>&1 | tail -8; echo "PE_EMPTY_UNSIG_RC=${PIPESTATUS[0]}"
"$W/bin/pecheck" "$W/uki/uki-empty-signed.efi" 2>&1 | tail -8; echo "PE_EMPTY_SIG_RC=${PIPESTATUS[0]}"
"$W/bin/pecheck" "$W/uki/uki-full-signed.efi" 2>&1 | tail -8; echo "PE_FULL_SIG_RC=${PIPESTATUS[0]}"
"$W/bin/pecheck" --strict "$W/uki/uki-empty-signed.efi" 2>&1 | tail -8; echo "PE_STRICT_RC=${PIPESTATUS[0]}"

echo "=== Building boot.img images via stock vs patched generate-boot-img.sh ==="
mkdir -p "$W/uki/rpmbuild"/{BUILD,RPMS,SOURCES,SPECS,SRPMS} "$W/uki/out-signed" "$W/uki/out-unsigned" "$W/uki/out-tampered" "$W/uki/out-stock-gbi"
cp "$W/uki/uki-full-signed.efi" "$W/uki/uki-full-tampered.efi"
python3 -c 'p="'"$W/uki/uki-full-tampered.efi"'"; f=open(p,"r+b"); f.seek(0x1b40000); b=f.read(1); f.seek(0x1b40000); f.write(bytes([b[0]^1])); f.close()'
sbverify --cert /usr/share/ovmf/PkKek-1-snakeoil.pem "$W/uki/uki-full-tampered.efi" 2>&1 || true

cat > "$W/uki/rpmbuild/SPECS/uki.spec" <<SPEC
%global debug_package %{nil}
%define _binary_payload w0.gzdio
Name: qubes-vmm-xen-unified
Version: 4.19.6r7+6.18.66r2
Release: 1.fc41
Summary: Real R4.3.2 UKI
License: GPLv3
%description
Real R4.3.2 UKI
%install
install -D -m 0700 $W/uki/uki-full-signed.efi %{buildroot}/boot/uki-xen-signed-%{version}-%{release}.efi
%files
%attr(700,root,root) /boot/uki-xen-signed-%{version}-%{release}.efi
SPEC
rpmbuild --define "_topdir $W/uki/rpmbuild" -bb "$W/uki/rpmbuild/SPECS/uki.spec" 2>&1 | tail -5
UKI_RPM=$(ls "$W/uki/rpmbuild/RPMS/x86_64/qubes-vmm-xen-unified-"*.rpm)
echo "--- Stock generate-boot-img.sh (72758f9) on real R4.3.2 UKI RPM ---"
sudo bash "$W/bin/generate-boot-img.sh" "$UKI_RPM" "$W/uki/out-stock-gbi" 2>&1 | tail -15; echo "STOCK_GBI_RC=${PIPESTATUS[0]}"
ls -lh "$W/uki/out-stock-gbi"
echo "--- Patched generate-boot-img.sh on real R4.3.2 UKI RPM ---"
cp "$W/bin/generate-boot-img.sh" "$W/uki/gbi-patched.sh"
patch "$W/uki/gbi-patched.sh" < /srv/qubes-lab/runs/completion-20261212/EXP-U42/patches/qubes-vmm-xen-unified-generate-boot-img.patch
sudo bash "$W/uki/gbi-patched.sh" "$UKI_RPM" "$W/uki/out-signed" 2>&1 | tail -15; echo "PATCHED_GBI_RC=${PIPESTATUS[0]}"
ls -lh "$W/uki/out-signed"
sha256sum "$W/uki/uki-full-signed.efi" "$W/uki/out-signed/bootx64.efi"

mk_bootimg() {
  local efi="$1" dst="$2"
  cp "$W/uki/out-signed/boot.img" "$dst"
  local lp=$(sudo losetup -P -f --show "$dst")
  local md=$(mktemp -d)
  sudo mount "${lp}p1" "$md"
  sudo cp "$efi" "$md/EFI/BOOT/bootx64.efi"
  sudo umount "$md"; rmdir "$md"
  sudo losetup -d "$lp"
}
mk_bootimg "$W/uki/uki-full-unsigned.efi" "$W/uki/boot-unsigned.img"
mk_bootimg "$W/uki/uki-full-tampered.efi" "$W/uki/boot-tampered.img"
mk_bootimg "$W/uki/uki-empty-signed.efi" "$W/uki/boot-empty-signed.img"

echo "=== 16A: Boot stock 25_unified_xen_linux from /boot (ext4) under OVMF ==="
WORK=$W S3=off SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 60; echo "UKI_16A_RC=$?"
grab_screen 16a-uki-grub-ext4
cp "$VM/com1.log" "$L/16a-uki-grub-ext4-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Loading Unified|chainload|File System Protocol|ErrCode|error:|Xen 4\.19' | head -25
stop_vm

echo "=== 16B & 16C setup: Copy uki-empty-signed.efi to NVMe ESP and configure 1-dash vs 2-dash ==="
WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/uki/boot-empty-signed.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "UKI_PREP_ESP2_RC=$?"
python3 "$W/bin/u42-d0.py" "$VM" 180 - <<'DOM0'
set -eu
trap 'umount /mnt/bimg 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
mkdir -p /mnt/bimg
mount -o ro /dev/sda1 /mnt/bimg
cp /mnt/bimg/EFI/BOOT/bootx64.efi /boot/efi/EFI/qubes/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi
ESPUUID=$(blkid -s UUID -o value /dev/nvme0n1p1)
cat > /etc/grub.d/40_custom <<EOF
#!/usr/bin/sh
exec tail -n +3 \$0
menuentry 'U42 UKI ESP 1-dash (stock 25_unified_xen_linux syntax)' --id u42-uki-1dash {
	insmod part_gpt
	insmod fat
	search --no-floppy --fs-uuid --set=root $ESPUUID
	echo 'Loading U42 UKI ESP 1-dash...'
	insmod chain
	chainloader /EFI/qubes/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi placeholder console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off -- placeholder root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
}
menuentry 'U42 UKI ESP 2-dash (fixed syntax)' --id u42-uki-2dash {
	insmod part_gpt
	insmod fat
	search --no-floppy --fs-uuid --set=root $ESPUUID
	echo 'Loading U42 UKI ESP 2-dash...'
	insmod chain
	chainloader /EFI/qubes/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi -- console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off -- root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
}
EOF
chmod 0755 /etc/grub.d/40_custom
rm -f /etc/grub.d/25_unified_xen_linux /boot/uki-xen-signed-*.efi
grub2-mkconfig -o /boot/grub2/grub.cfg
grub2-reboot u42-uki-1dash
DOM0
wait_off

echo "--- 16B: Booting UKI from ESP with stock 1-dash syntax ---"
WORK=$W S3=off SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
sleep 45
grab_screen 16b-1dash
cp "$VM/com1.log" "$L/16b-uki-grub-esp-1dash-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Loading U42|Using builtin|Xen 4\.19|Command line:|Kernel command line:|WARNING:|dracut|Panic|VFS:' | head -30
stop_vm

echo "--- 16C: Setting next_entry=u42-uki-2dash and booting UKI from ESP with fixed 2-dash syntax ---"
WORK=$W S3=off SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "UKI_16C_PREP_RC=$?"
python3 "$W/bin/u42-d0.py" "$VM" 60 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
grub2-reboot u42-uki-2dash
DOM0
wait_off

WORK=$W S3=off SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "UKI_16C_BOOT_RC=$?"
cp "$VM/com1.log" "$L/16c-uki-grub-esp-2dash-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Loading U42|Using builtin|Xen version|Command line:|Kernel command line:|Switch Root' | head -25
python3 "$W/bin/u42-d0.py" "$VM" 60 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== 16C LIVE UKI 2-DASH DOM0 ==="
uname -r; xl info | grep -E 'xen_version|xen_extra|commandline'; cat /proc/cmdline
DOM0
wait_off

echo "=== 16D: Standalone boot.img (from patched generate-boot-img.sh) under OVMF Secure Boot OFF ==="
boot_standalone() {
  local bimg="$1" sb="$2" vars="$3" logf="$4" unlock="$5" sbase="$6"
  stop_vm
  rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/vnc.sock" "$VM/qemu.pid"
  [ -f "$VM/com1.log" ] && mv -f "$VM/com1.log" "$VM/com1.prev.log"
  if [ "$sb" = 1 ]; then
    MACH="q35,smm=on,kernel-irqchip=split,accel=kvm,mem-merge=on"
    CODE=/usr/share/OVMF/OVMF_CODE_4M.secboot.fd
    cp /usr/share/OVMF/OVMF_VARS_4M.snakeoil.fd "$vars"
    sbargs=(-global driver=cfi.pflash01,property=secure,value=on)
  else
    MACH="q35,kernel-irqchip=split,accel=kvm,mem-merge=on"
    CODE=/usr/share/OVMF/OVMF_CODE_4M.fd
    cp /usr/share/OVMF/OVMF_VARS_4M.fd "$vars"
    sbargs=()
  fi
  echo "BOOT_STANDALONE bimg=$bimg sb=$sb host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
  qemu-system-x86_64 -name "qubes-u42" \
    -machine "$MACH" -cpu host,+vmx,+invtsc -smp 4 -m 6144 -global ICH9-LPC.disable_s3=1 "${sbargs[@]}" \
    -drive if=pflash,format=raw,unit=0,readonly=on,file="$CODE" \
    -drive if=pflash,format=raw,unit=1,file="$vars" \
    -drive file="$bimg",format=raw,snapshot=on,if=none,id=bimg0 -device ide-hd,bus=ide.0,drive=bimg0,bootindex=1 \
    -drive file="$VM/u42.qcow2",format=qcow2,if=none,id=nvme0,cache=writeback,discard=unmap -device nvme,serial=u42nvme,drive=nvme0 \
    -net none -device virtio-serial-pci \
    -chardev socket,id=hvc1,path="$VM/hvc1.sock",server=on,wait=off -device virtconsole,chardev=hvc1,name=hvc1 \
    -serial file:"$VM/com1.log" -qmp unix:"$VM/qmp.sock",server=on,wait=off -vnc unix:"$VM/vnc.sock" \
    -display none -pidfile "$VM/qemu.pid" -daemonize
  if [ "$unlock" = 1 ]; then
    python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "BOOT_RC=$?"
  else
    sleep 25
    grab_screen "$sbase"
  fi
  cp "$VM/com1.log" "$logf"
  tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Access Denied|Security Violation|failed to load|Using builtin|Xen version|Command line:|Kernel command line:|Switch Root' | head -25
}

boot_standalone "$W/uki/out-signed/boot.img" 0 "$VM/OVMF_VARS_4M.16d.fd" "$L/16d-uki-bootimg-sboff-com1.log" 1 "16d"
python3 "$W/bin/u42-d0.py" "$VM" 60 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== 16D: STANDALONE BOOT.IMG SECURE BOOT OFF ==="
uname -r; xl info | grep -E 'xen_version|xen_extra'
od -An -tx1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>&1 || true
DOM0
wait_off

echo "=== 16E-1: SECURE BOOT ON (snakeoil keys) + UNSIGNED UKI boot.img (MUST BE REFUSED!) ==="
boot_standalone "$W/uki/boot-unsigned.img" 1 "$VM/OVMF_VARS_4M.16e1.fd" "$L/16e1-uki-sb-unsigned-com1.log" 0 "16e1-sb-unsigned"
stop_vm

echo "=== 16E-2: SECURE BOOT ON (snakeoil keys) + 1-BYTE TAMPERED SIGNED UKI boot.img (MUST BE REFUSED!) ==="
boot_standalone "$W/uki/boot-tampered.img" 1 "$VM/OVMF_VARS_4M.16e2.fd" "$L/16e2-uki-sb-tampered-com1.log" 0 "16e2-sb-tampered"
stop_vm

echo "=== 16E-3: SECURE BOOT ON (snakeoil keys) + VALID SNAKEOIL-SIGNED UKI boot.img (MUST BOOT!) ==="
boot_standalone "$W/uki/out-signed/boot.img" 1 "$VM/OVMF_VARS_4M.16e3.fd" "$L/16e3-uki-sb-signed-com1.log" 1 "16e3-sb-signed"
python3 "$W/bin/u42-d0.py" "$VM" 90 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== 16E-3: LIVE SECURE BOOT ON DOM0 ==="
uname -r; xl info | grep -E 'xen_version|xen_extra|commandline'; cat /proc/cmdline
od -An -tx1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>&1 || true
bootctl status 2>&1 | grep -iE 'Secure Boot|Firmware|Measured' || true
echo "=== 16E-4 setup: add NVRAM entry for snakeoil-signed empty-[global] UKI with unsigned LoadOptions ==="
efibootmgr -c -d /dev/nvme0n1 -p 1 -L "U42 Signed UKI LoadOpts" -l '\EFI\qubes\uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi' -u '-- console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M smt=off no-real-mode edd=off -- root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap u42_unsigned_loadopts_marker=yes'
efibootmgr -v | grep -E 'BootOrder|U42 Signed UKI'
DOM0
wait_off

echo "=== 16E-4: SECURE BOOT ON + SIGNED EMPTY-[GLOBAL] UKI WITH UNSIGNED NVRAM LOADOPTIONS ==="
WORK=$W S3=off SECBOOT=1 TESTDISK=0 VARS_FILE=$VM/OVMF_VARS_4M.16e3.fd LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "UKI_16E4_RC=$?"
cp "$VM/com1.log" "$L/16e4-uki-sb-loadopts-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Using builtin|Xen version|Command line:|Kernel command line:|u42_unsigned_loadopts_marker' | head -25
python3 "$W/bin/u42-d0.py" "$VM" 60 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== 16E-4: VERIFY SECURE BOOT ON + UNSIGNED LOADOPTIONS IN /proc/cmdline ==="
od -An -tx1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>&1 || true
cat /proc/cmdline
xl info | grep xen_commandline
DOM0
wait_off
echo "WAVE6_DONE"
