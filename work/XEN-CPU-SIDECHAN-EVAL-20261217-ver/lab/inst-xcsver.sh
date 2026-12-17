#!/bin/bash
# XEN-CPU-SIDECHAN-EVAL-20261217-ver: unattended install of the signed Qubes OS R4.3.2 ISO into a throwaway nested
# lab "xcsver" on aws. Adapted from the p855 recipe: no disk encryption, no templates or service qubes (bare dom0),
# guest RAM not KSM-mergeable, lab-only root access over a virtio-serial sshd with a per-lab key.
set -u
LAB=xcsver
ISO=/srv/e2e/EXP-U72/iso/Qubes-R4.3.2-x86_64.iso
VM=/srv/e2e/$LAB/vm
X=$VM/x
mkdir -p "$VM" "$X" && cd "$VM" || exit 1
if [ -f qemu.pid ] && kill -0 "$(cat qemu.pid)" 2>/dev/null; then echo "lab $LAB already running"; exit 1; fi
rm -f qmp.sock qemu.pid
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=$LAB ksm_run=$(cat /sys/kernel/mm/ksm/run)" | tee install.info
sha256sum "$ISO" | tee -a install.info
LABEL=$(blkid -o value -s LABEL "$ISO")
[ -n "$LABEL" ] || { echo "no ISO label" >&2; exit 1; }
if [ ! -s "$X/xen" ]; then
  xorriso -osirrox on -indev "$ISO" -extract /images/pxeboot/xen.gz "$X/xen.gz" \
    -extract /images/pxeboot/vmlinuz "$X/vmlinuz" -extract /images/pxeboot/initrd.img "$X/initrd.img" >/dev/null 2>&1
  chmod u+w "$X"/*; gzip -dc "$X/xen.gz" > "$X/xen"
fi
sha256sum "$X/xen.gz" "$X/vmlinuz" "$X/initrd.img" | tee -a install.info
mkdir -p "$VM/key"; chmod 700 "$VM/key"
[ -f "$VM/key/id_ed25519" ] || ssh-keygen -q -t ed25519 -N "" -C "aws-$LAB" -f "$VM/key/id_ed25519"
PUBKEY=$(cat "$VM/key/id_ed25519.pub")
echo "label=$LABEL" | tee -a install.info

mkdir -p oem
cat > oem/ks.cfg <<EOF
text
skipx
firstboot --disable
zerombr
clearpart --all --initlabel --drives=sda
ignoredisk --only-use=sda
keyboard --vckeymap=us --xlayouts='us'
lang en_US.UTF-8
timezone UTC --utc
bootloader --location=mbr --boot-drive=sda
rootpw --plaintext <redacted>
user --name=user --groups=wheel,qubes --plaintext --password=<redacted>
autopart --type=thinp --encrypted --passphrase=<redacted>
poweroff

%packages --ignoremissing
@^qubes-xfce
openssh-server
%end

%post --log=/root/ks-post-$LAB.log
set -x
sed -i 's/^GRUB_CMDLINE_XEN_DEFAULT="/GRUB_CMDLINE_XEN_DEFAULT="console=com1 com1=115200,8n1 /' /etc/default/grub
sed -i 's/ console=none//g' /etc/default/grub
sed -i 's/^GRUB_CMDLINE_LINUX="/GRUB_CMDLINE_LINUX="console=hvc0 console=tty0 systemd.default_device_timeout_sec=900 /' /etc/default/grub
dd if=/dev/urandom of=/etc/luks-lab.key bs=64 count=1
chmod 400 /etc/luks-lab.key
for dev in \$(blkid -t TYPE=crypto_LUKS -o device); do echo -n qubeslab | cryptsetup luksAddKey --key-file=- "\$dev" /etc/luks-lab.key; done
sed -i -E 's#^(luks-[^ ]+ +UUID=[^ ]+) +none#\1 /etc/luks-lab.key#' /etc/crypttab
cat /etc/crypttab
echo 'install_items+=" /etc/luks-lab.key /etc/crypttab "' > /etc/dracut.conf.d/90-lab-key.conf
dracut -f --regenerate-all
sed -i 's/^GRUB_TIMEOUT=.*/GRUB_TIMEOUT=1/' /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg
grep -E '^GRUB_CMDLINE' /etc/default/grub
mkdir -p -m 700 /root/.ssh
echo '$PUBKEY' >> /root/.ssh/authorized_keys
chmod 600 /root/.ssh/authorized_keys
mkdir -p /etc/ssh/sshd_config.d
cat > /etc/ssh/sshd_config.d/10-lab.conf <<'CEOF'
ListenAddress 127.0.0.1
MaxSessions 16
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
systemctl enable lab-virtio-sshd.service
echo "XEN-CPU-SIDECHAN-EVAL-20261217-ver throwaway lab $LAB: bare Qubes OS R4.3.2 dom0, lab-only root ssh over virtio-serial" > /etc/qubes-lab-image
%end
EOF
grep -v -E 'ssh-ed25519' oem/ks.cfg >> install.info
rm -f oem-part.ext4 oem.img
mke2fs -q -t ext4 -L QUBES_OEM -d oem -F oem-part.ext4 64M
dd if=/dev/zero of=oem.img bs=1M count=67 status=none
printf 'label: gpt\nstart=2048, size=131072, type=0FC63DAF-8483-4772-8E79-3D69D8477DE4\n' | sfdisk -q oem.img
dd if=oem-part.ext4 of=oem.img bs=512 seek=2048 conv=notrunc status=none
rm -f oem-part.ext4
[ -f "$LAB.qcow2" ] || qemu-img create -q -f qcow2 "$LAB.qcow2" 60G
DOM0ARGS="inst.repo=hd:LABEL=$LABEL inst.ks=hd:LABEL=QUBES_OEM:/ks.cfg inst.text console=hvc0 plymouth.ignore-serial-consoles"
echo "xen args: console=com1 com1=115200,8n1 loglvl=all dom0_mem=4096M smt=off ; dom0 args: $DOM0ARGS" | tee -a install.info
qemu-system-x86_64 -name "qubes-$LAB-install" \
  -machine q35,kernel-irqchip=split,accel=kvm,mem-merge=off -cpu host,+vmx,+invtsc -smp 4 -m 8192 \
  -kernel "$X/xen" -append "console=com1 com1=115200,8n1 loglvl=all dom0_mem=4096M smt=off" \
  -initrd "$X/vmlinuz $DOM0ARGS,$X/initrd.img" \
  -device virtio-scsi-pci,id=scsi0 \
  -drive file="$VM/$LAB.qcow2",format=qcow2,if=none,id=hd0,cache=unsafe,discard=unmap -device scsi-hd,bus=scsi0.0,drive=hd0,bootindex=1 \
  -drive file="$VM/oem.img",format=raw,if=none,id=oem0,readonly=on -device scsi-hd,bus=scsi0.0,drive=oem0 \
  -drive file="$ISO",format=raw,media=cdrom,readonly=on,if=none,id=cd0 -device ide-cd,drive=cd0 \
  -net none -serial file:"$VM/install-serial.log" -display none -no-reboot \
  -qmp unix:"$VM/qmp.sock",server=on,wait=off -pidfile "$VM/qemu.pid" -daemonize
echo "QEMU_PID=$(cat qemu.pid)"
