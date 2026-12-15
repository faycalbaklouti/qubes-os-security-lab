#!/bin/bash
# lab-run.sh: the whole run in a private nested Qubes OS 4.3.2 lab (LW = work dir on the KVM host)
set -u
LW=${LW:?}
export LW
LAB=rev255f
VM=/srv/e2e/$LAB/vm
D0=$LW/lab/d0.sh
S=$LW/logs/lab-summary.txt
STEPS=$LW/logs/lab-steps.txt
DOM0LOG=$LW/logs/lab-dom0.txt

step() { echo "### $(date -u +%FT%TZ) $*" | tee -a "$STEPS"; }
d0() { echo "### dom0: $*" >> "$DOM0LOG"; $D0 "$@" >> "$DOM0LOG" 2>&1; }
must() { d0 "$@" || { step "STOP: failed in dom0: $*"; echo LAB-RUN-STOPPED | tee -a "$STEPS"; exit 1; }; }
arm() { # <name> <second disk 0|1> <expected result>
    local got size from to
    step "boot $1 (second disk: $2), expecting $3"
    bash "$LW/lab/lab-arm.sh" "$1" "$2" > /dev/null 2>&1
    got=$(grep -o -E 'RESULT [A-Z_0-9]+' "$LW/logs/lab-$1.result" | head -1 | cut -d' ' -f2)
    size=$(tr -d '\r' < "$LW/logs/lab-$1.console.txt" | grep -a -o -E 'Init\. ramdisk: [0-9a-f]+->[0-9a-f]+' | head -1 | sed -E 's/.*: ([0-9a-f]+)->([0-9a-f]+)/\1 \2/')
    read -r from to <<< "$size"
    [ -n "${to:-}" ] && size=$(( 0x$to - 0x$from ))
    echo "$1 | second disk: $2 | ramdisk bytes: ${size:-?} | expected: $3 | got: ${got:-nothing} | $([ "$got" = "$3" ] && echo as-expected || echo UNEXPECTED)" | tee -a "$S"
    [ "$got" = "$3" ] || { step "STOP: $1 was unexpected"; echo LAB-RUN-STOPPED | tee -a "$STEPS"; exit 1; }
}

step "start kvm_host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sh /srv/e2e/scripts/lab-capacity.sh 14 | tee -a "$STEPS"
mkdir -p "$VM"
[ -f "$VM/$LAB.qcow2" ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 "$VM/$LAB.qcow2"
[ -f "$VM/pool2.qcow2" ] || qemu-img create -q -f qcow2 "$VM/pool2.qcow2" 6G

arm M0-first-boot 0 DOM0_UP
step "dom0 access over ssh"
PUBKEY=$(cat /srv/e2e/lab1/vm/mux/id_ed25519.pub)
python3 /srv/e2e/scripts/dom0-exec.py "$VM/hvc1.sock" "mkdir -p -m 700 /root/.ssh && echo '$PUBKEY' >> /root/.ssh/authorized_keys && chmod 600 /root/.ssh/authorized_keys && systemctl enable --now sshd; systemctl is-active sshd" 90 >> "$DOM0LOG" 2>&1
d0 'mkdir -p /root/pr255 && echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)" && rpm -q dracut lvm2 cryptsetup systemd qubes-core-dom0-linux xen-hypervisor kernel && uname -r && cat /proc/cmdline && cat /etc/lvm/devices/system.devices && cat /etc/crypttab' || { step "STOP: no ssh to dom0"; echo LAB-RUN-STOPPED | tee -a "$STEPS"; exit 1; }
for f in "$LW"/rpms/*.rpm "$LW"/lab/dom0/*.sh; do
    $D0 "cat > /root/pr255/$(basename "$f")" < "$f"
done
d0 'cd /root/pr255 && chmod 0755 *.sh && sha256sum *.rpm && rpm -K qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41.x86_64.rpm'
step "no autostart, so that each boot is short"
d0 'for q in $(qvm-ls --raw-list); do [ "$q" = dom0 ] || qvm-prefs "$q" autostart False 2>/dev/null; done; qvm-shutdown --all --wait --timeout 300 2>&1 | tail -2; qvm-prefs work netvm ""; qvm-prefs work qrexec_timeout 1800; qvm-ls --raw-data --fields NAME,STATE | grep -v Halted'

step "images from each installed package"
must 'bash /root/pr255/swap.sh stock && bash /root/pr255/mkuki.sh stock'
must 'bash /root/pr255/swap.sh patched && bash /root/pr255/mkuki.sh patched'
must 'bash /root/pr255/swap.sh reverted && bash /root/pr255/mkuki.sh reverted'
d0 'cd /root/pr255 && sha256sum initramfs-hostonly-*.img uki-*/initramfs.img'

step "no-hostonly initramfs of each unified image"
must 'bash /root/pr255/usenoho.sh stock'
arm U1-noho-stock 1 SECOND_DISK_ROOT
arm M1 0 DOM0_UP
must 'bash /root/pr255/swap.sh patched && bash /root/pr255/usenoho.sh patched'
arm U2-noho-patched 1 DOM0_UP
must 'bash /root/pr255/qubetest.sh work'
must 'bash /root/pr255/usenoho.sh reverted'
arm U3-noho-reverted 1 SECOND_DISK_ROOT
arm M2 0 DOM0_UP

step "hostonly initramfs of each package"
must 'bash /root/pr255/swap.sh stock'
arm H1-hostonly-stock 1 SECOND_DISK_ROOT
arm M3 0 DOM0_UP
must 'bash /root/pr255/swap.sh patched'
arm H2-hostonly-patched 1 DOM0_UP
must 'bash /root/pr255/qubetest.sh work'
must 'bash /root/pr255/swap.sh reverted'
arm H3-hostonly-reverted 1 SECOND_DISK_ROOT
arm M4 0 DOM0_UP

step "a second LVM pool added later, with a qube on it"
must 'bash /root/pr255/swap.sh patched'
must 'bash /root/pr255/pool2.sh'
arm R1-hostonly-patched-pool2 1 DOM0_UP
must 'vgs; bash /root/pr255/qubetest.sh work-pool2 pool2'
must 'bash /root/pr255/usenoho.sh patched'
arm R2-noho-patched-pool2 1 DOM0_UP
must 'vgs; bash /root/pr255/qubetest.sh work-pool2 pool2'
arm R3-noho-patched-no-second-disk 0 DOM0_UP
must 'bash /root/pr255/swap.sh stock; rpm -q qubes-core-dom0-linux; rpm -V qubes-core-dom0-linux && echo "stock package restored, rpm -V clean"'
step "done"
echo LAB-RUN-DONE | tee -a "$STEPS"
