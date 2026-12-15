#!/bin/bash
# EXP-U42 wave 6: R4.3.2 unified image build, signing, pecheck, boot.img, GRUB chainload and Secure Boot runs
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U42/scratch
VM=$W/vm
L=$W/logs
KVER=6.18.66-2.qubes.fc41.x86_64
UKI=uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi
echo "WAVE6 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null) date=$(date -u +%FT%TZ)"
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
normal_boot_set_next() {
  local entry="$1" label="$2"
  WORK=$W S3=off SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
  python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "${label}_PREP_BOOT_RC=$?"
  python3 "$W/bin/u42-d0.py" "$VM" 90 - <<DOM0
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
grub2-reboot '$entry'
grub2-editenv list
DOM0
  wait_off
}

echo "=== 16: COLLECT UKI INPUTS FROM THE UPDATED R4.3.2 DOM0 (Xen 4.19.6-7, kernel $KVER) ==="
stop_vm
cp "$VM/u42-updated.qcow2" "$VM/u42.qcow2"
cp "$VM/OVMF_VARS_4M.updated.fd" "$VM/OVMF_VARS_4M.fd"
rm -f "$W/build/uki-xfer.img"
D=$(mktemp -d)
cp "$W/bin/25_unified_xen_linux" "$D/"
mke2fs -q -t ext4 -O ^metadata_csum_seed,^orphan_file -L U42_UKI -d "$D" "$W/build/uki-xfer.img" 400M
rm -rf "$D"

WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/build/uki-xfer.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "UKI_INPUT_BOOT_RC=$?"
python3 "$W/bin/u42-d0.py" "$VM" 600 - <<'DOM0'
set -eu
trap 'umount /mnt/uki 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
KVER=6.18.66-2.qubes.fc41.x86_64
mkdir -p /mnt/uki
mount LABEL=U42_UKI /mnt/uki
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r)"
rpm -q xen-hypervisor kernel qubes-core-dom0-linux binutils 2>&1 || true
printf '[global]\n' > /mnt/uki/empty.cfg
cat > /mnt/uki/full.cfg <<EOF
[global]
default=qubes

[qubes]
options=console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
kernel=placeholder root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
EOF
cp /boot/efi/EFI/qubes/xen-4.19.6.efi "/boot/vmlinuz-$KVER" "/boot/initramfs-$KVER.img" /mnt/uki/
cp /usr/lib/qubes/uki-generate /mnt/uki/uki-generate.dom0
sha256sum /mnt/uki/xen-4.19.6.efi "/mnt/uki/vmlinuz-$KVER" "/mnt/uki/initramfs-$KVER.img" /mnt/uki/uki-generate.dom0
if command -v objcopy >/dev/null 2>&1 && command -v objdump >/dev/null 2>&1; then
  /usr/lib/qubes/uki-generate /boot/efi/EFI/qubes/xen-4.19.6.efi /mnt/uki/empty.cfg "/boot/vmlinuz-$KVER" "/boot/initramfs-$KVER.img" /mnt/uki/uki-empty-unsigned.efi
  /usr/lib/qubes/uki-generate /boot/efi/EFI/qubes/xen-4.19.6.efi /mnt/uki/full.cfg "/boot/vmlinuz-$KVER" "/boot/initramfs-$KVER.img" /mnt/uki/uki-full-unsigned.efi
  echo "UKI_BUILT_IN=dom0"
else
  echo "UKI_BUILT_IN=host (objcopy/objdump not installed in dom0)"
fi
install -m 0755 /mnt/uki/25_unified_xen_linux /etc/grub.d/25_unified_xen_linux
ls -la /mnt/uki
DOM0
wait_off

echo "=== 16 host: build (if needed), snakeoil-sign, pecheck, generate-boot-img.sh stock vs patched ==="
mkdir -p "$W/uki"
rm -rf "$W/uki/"*
M=$(mktemp -d)
sudo mount -o ro "$W/build/uki-xfer.img" "$M"
for f in uki-empty-unsigned.efi uki-full-unsigned.efi; do [ -s "$M/$f" ] && cp "$M/$f" "$W/uki/"; done
if [ ! -s "$W/uki/uki-empty-unsigned.efi" ]; then
  echo "--- building UKIs on the KVM host with the uki-generate copied from dom0 ($(objcopy --version | head -1)) ---"
  python3 "$M/uki-generate.dom0" "$M/xen-4.19.6.efi" "$M/empty.cfg" "$M/vmlinuz-$KVER" "$M/initramfs-$KVER.img" "$W/uki/uki-empty-unsigned.efi"; echo "UKI_EMPTY_RC=$?"
  python3 "$M/uki-generate.dom0" "$M/xen-4.19.6.efi" "$M/full.cfg" "$M/vmlinuz-$KVER" "$M/initramfs-$KVER.img" "$W/uki/uki-full-unsigned.efi"; echo "UKI_FULL_RC=$?"
fi
sha256sum "$M/xen-4.19.6.efi" "$M/vmlinuz-$KVER" "$M/initramfs-$KVER.img" "$M/uki-generate.dom0"
sudo umount "$M"; rmdir "$M"
objdump -h "$W/uki/uki-full-unsigned.efi" | grep -E ' \.(config|kernel|ramdisk|text|reloc) ' || true
openssl pkey -in /usr/share/ovmf/PkKek-1-snakeoil.key -passin pass:snakeoil -out "$W/uki/snakeoil.key"
sbsign --key "$W/uki/snakeoil.key" --cert /usr/share/ovmf/PkKek-1-snakeoil.pem --output "$W/uki/uki-empty-signed.efi" "$W/uki/uki-empty-unsigned.efi"
sbsign --key "$W/uki/snakeoil.key" --cert /usr/share/ovmf/PkKek-1-snakeoil.pem --output "$W/uki/uki-full-signed.efi" "$W/uki/uki-full-unsigned.efi"
sbverify --cert /usr/share/ovmf/PkKek-1-snakeoil.pem "$W/uki/uki-empty-signed.efi"
sbverify --cert /usr/share/ovmf/PkKek-1-snakeoil.pem "$W/uki/uki-full-signed.efi"
echo "=== pecheck (stock fce643c) on the real R4.3.2 UKIs ==="
for f in uki-empty-unsigned uki-empty-signed uki-full-signed; do
  "$W/bin/pecheck" "$W/uki/$f.efi" > "$W/uki/pecheck-$f.txt" 2>&1; echo "PE_DEFAULT $f rc=$?"; tail -3 "$W/uki/pecheck-$f.txt"
  "$W/bin/pecheck" --strict "$W/uki/$f.efi" > "$W/uki/pecheck-strict-$f.txt" 2>&1; echo "PE_STRICT $f rc=$?"; tail -3 "$W/uki/pecheck-strict-$f.txt"
done

cp "$W/uki/uki-full-signed.efi" "$W/uki/uki-full-tampered.efi"
python3 -c 'import sys; p=sys.argv[1]; f=open(p,"r+b"); f.seek(0x1b40000); b=f.read(1); f.seek(0x1b40000); f.write(bytes([b[0]^1])); f.close()' "$W/uki/uki-full-tampered.efi"
sbverify --cert /usr/share/ovmf/PkKek-1-snakeoil.pem "$W/uki/uki-full-tampered.efi" 2>&1; echo "SBVERIFY_TAMPERED_RC=$?"
sha256sum "$W/uki/"*.efi

mkdir -p "$W/uki/rpmbuild"/{BUILD,RPMS,SOURCES,SPECS,SRPMS} "$W/uki/out-signed" "$W/uki/out-stock-gbi"
cat > "$W/uki/rpmbuild/SPECS/uki.spec" <<SPEC
%global debug_package %{nil}
%define _binary_payload w0.gzdio
Name: qubes-vmm-xen-unified
Version: 4.19.6r7+6.18.66r2
Release: 1.fc41
Summary: R4.3.2 UKI test package (same file layout as qubes-vmm-xen-unified 72758f9)
License: GPLv3
%description
R4.3.2 UKI test package
%install
install -D -m 0700 $W/uki/uki-full-signed.efi %{buildroot}/boot/uki-xen-signed-%{version}-%{release}.efi
%files
%attr(700,root,root) /boot/uki-xen-signed-%{version}-%{release}.efi
SPEC
rpmbuild --define "_topdir $W/uki/rpmbuild" -bb "$W/uki/rpmbuild/SPECS/uki.spec" 2>&1 | tail -3
UKI_RPM=$(ls "$W/uki/rpmbuild/RPMS/x86_64/qubes-vmm-xen-unified-"*.rpm)
rpm -qlp "$UKI_RPM"
echo "--- stock generate-boot-img.sh (72758f9) on the UKI RPM ---"
sudo bash "$W/bin/generate-boot-img.sh" "$UKI_RPM" "$W/uki/out-stock-gbi" > "$W/uki/gbi-stock.log" 2>&1; echo "STOCK_GBI_RC=$?"
grep -vE '^\+ ' "$W/uki/gbi-stock.log" | tail -6
ls -l "$W/uki/out-stock-gbi"
echo "--- patched generate-boot-img.sh on the UKI RPM ---"
cp "$W/bin/generate-boot-img.sh" "$W/uki/gbi-patched.sh"
patch "$W/uki/gbi-patched.sh" < /srv/qubes-lab/runs/completion-20261212/EXP-U42/patches/qubes-vmm-xen-unified-generate-boot-img.patch
sudo bash "$W/uki/gbi-patched.sh" "$UKI_RPM" "$W/uki/out-signed" > "$W/uki/gbi-patched.log" 2>&1; echo "PATCHED_GBI_RC=$?"
grep -vE '^\+ ' "$W/uki/gbi-patched.log" | tail -8
ls -l "$W/uki/out-signed"
sha256sum "$W/uki/uki-full-signed.efi" "$W/uki/out-signed/bootx64.efi"
sudo chown -R "$(id -u):$(id -g)" "$W/uki/out-signed" "$W/uki/out-stock-gbi"

mk_bootimg() {
  local efi="$1" dst="$2"
  cp "$W/uki/out-signed/boot.img" "$dst"
  local lp md
  lp=$(sudo losetup -P -f --show "$dst")
  md=$(mktemp -d)
  sudo mount "${lp}p1" "$md"
  sudo cp "$efi" "$md/EFI/BOOT/bootx64.efi"
  sudo umount "$md"; rmdir "$md"
  sudo losetup -d "$lp"
}
mk_bootimg "$W/uki/uki-full-unsigned.efi" "$W/uki/boot-unsigned.img"
mk_bootimg "$W/uki/uki-full-tampered.efi" "$W/uki/boot-tampered.img"
mk_bootimg "$W/uki/uki-empty-signed.efi" "$W/uki/boot-empty-signed.img"

echo "=== 16 setup: copy the snakeoil-signed empty-[global] UKI into /boot and the ESP, add 1-dash/2-dash test entries ==="
WORK=$W S3=off SECBOOT=0 TESTDISK=0 EXTRA_DISK=$W/uki/boot-empty-signed.img LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "UKI_SETUP_BOOT_RC=$?"
python3 "$W/bin/u42-d0.py" "$VM" 300 - <<'DOM0'
set -eu
trap 'umount /mnt/bimg 2>/dev/null || true; sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
UKI=uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi
mkdir -p /mnt/bimg
mount -o ro /dev/sda1 /mnt/bimg
cp /mnt/bimg/EFI/BOOT/bootx64.efi "/boot/$UKI"
cp /mnt/bimg/EFI/BOOT/bootx64.efi "/boot/efi/EFI/qubes/$UKI"
sha256sum /mnt/bimg/EFI/BOOT/bootx64.efi "/boot/$UKI" "/boot/efi/EFI/qubes/$UKI"
df -h /boot /boot/efi
ESPUUID=$(blkid -s UUID -o value /dev/nvme0n1p1)
cat > /etc/grub.d/40_custom <<EOF
#!/usr/bin/sh
exec tail -n +3 \$0
menuentry 'U42 UKI ESP 1-dash (same layout as stock 25_unified_xen_linux)' --id u42-uki-1dash {
	insmod part_gpt
	insmod fat
	search --no-floppy --fs-uuid --set=root $ESPUUID
	echo 'Loading U42 UKI ESP 1-dash...'
	insmod chain
	chainloader /EFI/qubes/$UKI placeholder console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off -- placeholder root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
}
menuentry 'U42 UKI ESP 2-dash (image name, --, Xen options, --, dom0 options)' --id u42-uki-2dash {
	insmod part_gpt
	insmod fat
	search --no-floppy --fs-uuid --set=root $ESPUUID
	echo 'Loading U42 UKI ESP 2-dash...'
	insmod chain
	chainloader /EFI/qubes/$UKI placeholder -- console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off -- root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
}
EOF
chmod 0755 /etc/grub.d/40_custom
grub2-mkconfig -o /boot/grub2/grub.cfg
echo "=== entry generated by stock 25_unified_xen_linux (72758f9) ==="
grep -n -A 16 "uki-xen-gnulinux-simple" /boot/grub2/grub.cfg | head -24 || echo NO_UKI_ENTRY
grep -n "u42-uki-" /boot/grub2/grub.cfg || true
grub2-reboot 'uki-xen-gnulinux-simple-/dev/mapper/qubes_dom0-root'
grub2-editenv list
DOM0
wait_off

echo "=== 16A: stock 25_unified_xen_linux entry, UKI chainloaded from /boot (ext4) ==="
WORK=$W S3=off SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 150; echo "UKI_16A_RC=$?"
grab_screen 16a-uki-grub-ext4
cp "$VM/com1.log" "$L/16a-uki-grub-ext4-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Loading Unified|chainload|File System Protocol|EFI loader|ErrCode|error:|\(XEN\) Command line' | head -25
stop_vm

normal_boot_set_next u42-uki-1dash 16B
echo "=== 16B: UKI chainloaded from the ESP with the 1-dash layout of stock 25_unified_xen_linux ==="
WORK=$W S3=off SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
sleep 60
grab_screen 16b-1dash-60s
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Loading U42|Using builtin|EFI loader|WARNING|\(XEN\)|Command line' | head -20
echo "--- 16B: Xen has no serial console with this layout; typing the LUKS passphrase blind via QMP ---"
python3 "$W/bin/u42-qmp.py" "$VM/qmp.sock" text $'qubeslab\n' >/dev/null 2>&1 || true
sleep 90
grab_screen 16b-1dash-150s
if timeout 240 python3 "$W/bin/u42-d0.py" "$VM" 90 - <<'DOM0'
echo "=== 16B LIVE UKI 1-DASH DOM0 ==="
uname -r
xl info | grep -E 'xen_version|xen_extra|xen_commandline'
echo "dom0 /proc/cmdline: [$(cat /proc/cmdline)]"
xl dmesg | grep -iE 'Command line|smt' | head -5
(sleep 1; systemctl poweroff) >/dev/null 2>&1 &
DOM0
then echo "16B_DOM0_QUERY_OK"; else echo "16B_DOM0_QUERY_RC=$?"; fi
sleep 60
grab_screen 16b-1dash-end
cp "$VM/com1.log" "$L/16b-uki-grub-esp-1dash-com1.log"
wait_off

normal_boot_set_next u42-uki-2dash 16C
echo "=== 16C: UKI chainloaded from the ESP with image name, --, Xen options, --, dom0 options ==="
WORK=$W S3=off SECBOOT=0 TESTDISK=0 LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "UKI_16C_BOOT_RC=$?"
cp "$VM/com1.log" "$L/16c-uki-grub-esp-2dash-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Loading U42|Using builtin|EFI loader|\(XEN\) Command line|Kernel command line:' | head -20
python3 "$W/bin/u42-d0.py" "$VM" 90 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== 16C LIVE UKI 2-DASH DOM0 ==="
uname -r
xl info | grep -E 'xen_version|xen_extra|xen_commandline'
echo "dom0 /proc/cmdline: [$(cat /proc/cmdline)]"
DOM0
wait_off

boot_standalone() {
  local bimg="$1" sb="$2" vars="$3" logf="$4" unlock="$5" sbase="$6"
  stop_vm
  rm -f "$VM/qmp.sock" "$VM/hvc1.sock" "$VM/vnc.sock" "$VM/qemu.pid"
  [ -f "$VM/com1.log" ] && mv -f "$VM/com1.log" "$VM/com1.prev.log"
  local MACH CODE
  local sbargs=()
  if [ "$sb" = 1 ]; then
    MACH="q35,smm=on,kernel-irqchip=split,accel=kvm,mem-merge=on"
    CODE=/usr/share/OVMF/OVMF_CODE_4M.secboot.fd
    cp /usr/share/OVMF/OVMF_VARS_4M.snakeoil.fd "$vars"
    sbargs=(-global driver=cfi.pflash01,property=secure,value=on)
  else
    MACH="q35,kernel-irqchip=split,accel=kvm,mem-merge=on"
    CODE=/usr/share/OVMF/OVMF_CODE_4M.fd
    cp /usr/share/OVMF/OVMF_VARS_4M.fd "$vars"
  fi
  echo "BOOT_STANDALONE bimg=$bimg sb=$sb code=$CODE host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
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
    sleep 40
    grab_screen "$sbase"
  fi
  cp "$VM/com1.log" "$logf"
  tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Access Denied|Security Violation|failed to load|Using builtin|EFI loader|\(XEN\) Command line|Kernel command line:' | head -25
}

echo "=== 16D: standalone boot.img from the patched generate-boot-img.sh, OVMF Secure Boot OFF ==="
boot_standalone "$W/uki/out-signed/boot.img" 0 "$VM/OVMF_VARS_4M.16d.fd" "$L/16d-uki-bootimg-sboff-com1.log" 1 16d
python3 "$W/bin/u42-d0.py" "$VM" 90 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== 16D: STANDALONE BOOT.IMG, SECURE BOOT OFF ==="
uname -r
xl info | grep -E 'xen_version|xen_extra|xen_commandline'
echo "dom0 /proc/cmdline: [$(cat /proc/cmdline)]"
od -An -tx1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>&1 || true
DOM0
wait_off

echo "=== 16E-1: Secure Boot ON (snakeoil PK/KEK/db) + UNSIGNED UKI boot.img ==="
boot_standalone "$W/uki/boot-unsigned.img" 1 "$VM/OVMF_VARS_4M.16e1.fd" "$L/16e1-uki-sb-unsigned-com1.log" 0 16e1-sb-unsigned
stop_vm

echo "=== 16E-2: Secure Boot ON + snakeoil-signed UKI with one byte flipped at 0x1b40000 ==="
boot_standalone "$W/uki/boot-tampered.img" 1 "$VM/OVMF_VARS_4M.16e2.fd" "$L/16e2-uki-sb-tampered-com1.log" 0 16e2-sb-tampered
stop_vm

echo "=== 16E-3: Secure Boot ON + snakeoil-signed UKI boot.img ==="
boot_standalone "$W/uki/out-signed/boot.img" 1 "$VM/OVMF_VARS_4M.16e3.fd" "$L/16e3-uki-sb-signed-com1.log" 1 16e3-sb-signed
python3 "$W/bin/u42-d0.py" "$VM" 120 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== 16E-3: LIVE DOM0 UNDER SECURE BOOT ==="
uname -r
xl info | grep -E 'xen_version|xen_extra|xen_commandline'
echo "dom0 /proc/cmdline: [$(cat /proc/cmdline)]"
od -An -tx1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>&1 || true
bootctl status 2>&1 | grep -iE 'Secure Boot|Firmware:' || true
echo "=== 16E-4 setup: NVRAM entry for the snakeoil-signed empty-[global] UKI on the NVMe ESP, with load options written from dom0 ==="
LO=/root/u42-loadopts.bin
printf '%s' 'placeholder -- console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M smt=off no-real-mode edd=off -- root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap u42_unsigned_loadopts_marker=yes' | iconv -f ASCII -t UTF-16LE > "$LO"
printf '\000\000' >> "$LO"
efibootmgr -c -d /dev/nvme0n1 -p 1 -L "U42 Signed UKI LoadOpts" -l '\EFI\qubes\uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi' -@ "$LO" | grep -E 'BootOrder|U42 Signed UKI'
NUM=$(efibootmgr | awk '/U42 Signed UKI LoadOpts/{gsub(/^Boot|\*$/,"",$1); print $1}')
echo "NVRAM Boot$NUM last bytes (load options must end in 00 00):"
od -An -tx1 "/sys/firmware/efi/efivars/Boot${NUM}-8be4df61-93ca-11d2-aa0d-00e098032b8c" | tail -2
sha256sum /boot/efi/EFI/qubes/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi
DOM0
wait_off

echo "=== 16E-4: Secure Boot ON + signed empty-[global] UKI started from that NVRAM entry ==="
WORK=$W S3=off SECBOOT=1 TESTDISK=0 VARS_FILE=$VM/OVMF_VARS_4M.16e3.fd LAB_MEM=6144 LAB_SMP=4 bash "$W/bin/u42-boot-disk.sh"
python3 "$W/bin/u42-unlock.py" "$VM" 240; echo "UKI_16E4_RC=$?"
cp "$VM/com1.log" "$L/16e4-uki-sb-loadopts-com1.log"
tr -d '\r' < "$VM/com1.log" | grep -aE 'BdsDxe|Access Denied|Using builtin|EFI loader|\(XEN\) Command line|Kernel command line:' | head -20
python3 "$W/bin/u42-d0.py" "$VM" 90 - <<'DOM0'
set -eu
trap 'sync; (sleep 1; systemctl poweroff) >/dev/null 2>&1 &' EXIT
echo "=== 16E-4: SECURE BOOT STATE AND COMMAND LINES TAKEN FROM NVRAM LOAD OPTIONS ==="
od -An -tx1 /sys/firmware/efi/efivars/SecureBoot-8be4df61-93ca-11d2-aa0d-00e098032b8c 2>&1 || true
efibootmgr | grep -E 'BootCurrent|U42 Signed UKI'
xl info | grep -E 'xen_version|xen_commandline'
echo "dom0 /proc/cmdline: [$(cat /proc/cmdline)]"
DOM0
wait_off
echo "WAVE6_DONE"
