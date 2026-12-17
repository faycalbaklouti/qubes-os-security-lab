#!/bin/bash
# R44-LAB-EXP-U36: unattended install of the Qubes OS devel ISO into lab u36v; the Qubes initial setup runs at first boot.
set -u
LAB=u36v
E=/srv/e2e/$LAB
ISO=$E/iso/Qubes-devel.202612061907-x86_64.iso
X=$E/iso/x
VM=$E/vm
cd "$VM" || exit 1
if [ -f qemu.pid ] && kill -0 "$(cat qemu.pid)" 2>/dev/null; then echo "lab $LAB already running"; exit 1; fi
rm -f qmp.sock vnc.sock qemu.pid
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=$LAB ksm_run=$(cat /sys/kernel/mm/ksm/run)" | tee install.info
sha256sum "$ISO" "$X/xen" "$X/vmlinuz" "$X/initrd.img" | tee -a install.info
LABEL=$(blkid -o value -s LABEL "$ISO")
[ -n "$LABEL" ] || { echo "no ISO label" >&2; exit 1; }
PUBKEY=$(cat mux/id_ed25519.pub)
echo "label=$LABEL" | tee -a install.info

mkdir -p oem
cat > oem/ks.cfg <<EOF
text
firstboot --enable
zerombr
clearpart --all --initlabel --drives=sda
ignoredisk --only-use=sda
keyboard --vckeymap=us --xlayouts='us'
lang en_US.UTF-8
timezone UTC --utc
bootloader --location=mbr --boot-drive=sda
rootpw --plaintext REDACTED
user --name=user --groups=wheel,qubes --plaintext --password=REDACTED
autopart --type=thinp --encrypted --passphrase=REDACTED
xconfig --startxonboot
poweroff

%packages
@^qubes-xfce
%end

%addon org_qubes_os_initial_setup
system_vms true
disp_firewallvm_and_usbvm true
default_vms true
whonix_vms true
whonix_default false
usbvm false
usbvm_with_netvm false
templates_to_install fedora-44-xfce debian-13-xfce whonix-gateway-18 whonix-workstation-18
default_template fedora-44-xfce
%end

%post --log=/root/ks-post-u36v.log
set -x
sed -i -e 's/^GRUB_CMDLINE_XEN_DEFAULT="/GRUB_CMDLINE_XEN_DEFAULT="console=vga,com1 com1=115200,8n1 /' \
  -e '/^GRUB_CMDLINE_XEN_DEFAULT=/s/ console=none//g' /etc/default/grub
sed -i 's/^GRUB_CMDLINE_LINUX="/GRUB_CMDLINE_LINUX="console=hvc0 console=tty0 /' /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg
grep -E '^GRUB_CMDLINE' /etc/default/grub
mkdir -p -m 700 /root/.ssh
echo '$PUBKEY' >> /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys
mkdir -p /etc/ssh/sshd_config.d
cat > /etc/ssh/sshd_config.d/10-labmux.conf <<'CEOF'
ListenAddress 127.0.0.1
AllowTcpForwarding local
MaxSessions 64
MaxStartups 64:30:128
LoginGraceTime 600
CEOF
mkdir -p /usr/local/sbin
cat > /usr/local/sbin/lab-virtio-sshd <<'PYEOF'
#!/usr/bin/python3
import os, select, time
fd = os.open("/dev/virtio-ports/dom0-ssh", os.O_RDWR)
poll = select.poll()
poll.register(fd, select.POLLIN)
while any(events & select.POLLHUP for _, events in poll.poll(1000)):
    time.sleep(0.2)
os.dup2(fd, 0)
os.dup2(fd, 1)
os.execv("/usr/sbin/sshd", ["sshd", "-i", "-e"])
PYEOF
chmod 755 /usr/local/sbin/lab-virtio-sshd
cat > /etc/systemd/system/lab-virtio-sshd.service <<'UNITEOF'
[Unit]
Description=Lab only: sshd on the dom0-ssh virtio-serial port
ConditionPathExists=/dev/virtio-ports/dom0-ssh
ConditionPathExists=/usr/sbin/sshd
StartLimitIntervalSec=0

[Service]
ExecStart=/usr/local/sbin/lab-virtio-sshd
Restart=always
RestartSec=1

[Install]
WantedBy=multi-user.target
UNITEOF
mkdir -p /etc/systemd/system-preset
cat > /etc/systemd/system-preset/00-lab-u36v.preset <<'PEOF'
enable serial-getty@.service hvc1
enable lab-virtio-sshd.service
enable sshd.service
PEOF
systemctl enable serial-getty@hvc1.service lab-virtio-sshd.service
cat > /etc/qubes-lab-image <<'IEOF'
R44-LAB-EXP-U36 nested lab u36v: Qubes OS R4.4 development (rdevel), installed from Qubes-devel.202612061907-x86_64.iso
(signed by the Qubes OS Weekly Builds Signing Key 9B7E61D3BB70C4B1335CE5B67B72A119CCCA57BB). Lab-only settings: hvc1 root
getty, lab password and LUKS passphrase, no sys-usb, LABMUX sshd on the virtio-serial port. Not a production system.
IEOF
%end
EOF
sed 's/--password=[^ ]*/--password=REDACTED/; s/--passphrase=[^ ]*/--passphrase=REDACTED/; s/^rootpw --plaintext .*/rootpw --plaintext REDACTED/' oem/ks.cfg >> install.info
rm -f oem-part.ext4 oem.img
mke2fs -q -t ext4 -L QUBES_OEM -d oem -F oem-part.ext4 64M
dd if=/dev/zero of=oem.img bs=1M count=67 status=none
printf 'label: gpt\nstart=2048, size=131072, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4\n' | sfdisk -q oem.img
dd if=oem-part.ext4 of=oem.img bs=512 seek=2048 conv=notrunc status=none
rm -f oem-part.ext4
[ -f "$LAB.qcow2" ] || qemu-img create -q -f qcow2 "$LAB.qcow2" 160G
DOM0ARGS="inst.repo=hd:LABEL=$LABEL inst.ks=hd:LABEL=QUBES_OEM:/ks.cfg inst.text console=hvc0 plymouth.ignore-serial-consoles"
XENARGS="console=com1 com1=115200,8n1 loglvl=all dom0_mem=8192M smt=off"
echo "xen args: $XENARGS ; dom0 args: $DOM0ARGS" | tee -a install.info
qemu-system-x86_64 -name "qubes-$LAB-install" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off -cpu host,+vmx,+invtsc -smp 12 -m 16384 \
  -kernel "$X/xen" -append "$XENARGS" \
  -initrd "$X/vmlinuz $DOM0ARGS,$X/initrd.img" \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$VM/$LAB.qcow2",format=qcow2,if=none,id=hd0,cache=unsafe,discard=unmap -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -drive file="$VM/oem.img",format=raw,if=none,id=oem0,readonly=on -device scsi-hd,bus=scsi0.0,drive=oem0 \
  -drive file="$ISO",format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 \
  -net none -serial file:"$VM/install-serial.log" -display none -no-reboot \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off -vnc unix:"$VM/vnc.sock" -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU_PID=$(cat qemu.pid) started=$(date -u +%FT%TZ)" | tee -a install.info
