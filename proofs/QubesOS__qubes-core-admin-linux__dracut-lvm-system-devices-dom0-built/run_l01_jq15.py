#!/usr/bin/env python3
import os
import socket
import subprocess
import sys
import time

W = "/srv/qubes-lab/runs/completion-20261212/JQ15-U9/l01"
LUKS_UUID = "40b2c296-9944-486c-b67c-261fef8c126e"
LUKS_UUID_NODASH = LUKS_UUID.replace("-", "")
PASS = "TestPassphraseL01!"

INIT_C = r'''
#include <dirent.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/reboot.h>
#include <sys/stat.h>
#include <unistd.h>

int main(void) {
    mkdir("/dev", 0755);
    mount("devtmpfs", "/dev", "devtmpfs", 0, NULL);
    mkdir("/sys", 0755);
    mount("sysfs", "/sys", "sysfs", 0, NULL);
    int fd = open("/dev/console", O_RDWR);
    if (fd >= 0) {
        dup2(fd, 0);
        dup2(fd, 1);
        dup2(fd, 2);
    }
    printf("\n=== L01-INIT-RESULT: %s ===\n", WHICH_DISK);
    DIR *d = opendir("/dev/mapper");
    if (d) {
        struct dirent *de;
        while ((de = readdir(d)) != NULL) {
            if (de->d_name[0] != '.')
                printf("L01-MAPPER: %s\n", de->d_name);
        }
        closedir(d);
    }
    FILE *af = fopen("/sys/bus/usb/devices/usb1/authorized_default", "r");
    if (af) {
        char buf[32] = {0};
        if (fgets(buf, sizeof(buf), af))
            printf("USB1-AUTHORIZED-DEFAULT: %s", buf);
        fclose(af);
    }
    fflush(stdout);
    sync();
    sleep(2);
    reboot(RB_POWER_OFF);
    return 0;
}
'''

def run(cmd, **kw):
    print("+", cmd, flush=True)
    return subprocess.run(cmd, shell=True, check=True, text=True, **kw)

def populate_rootfs(mnt, init_bin):
    run(f"sudo mkdir -p {mnt}/sbin {mnt}/usr/lib/systemd {mnt}/dev {mnt}/proc {mnt}/sys {mnt}/etc {mnt}/run")
    run(f"sudo install -m 0755 {init_bin} {mnt}/sbin/init")
    run(f"sudo ln -sf /sbin/init {mnt}/usr/lib/systemd/systemd")
    run(f"printf 'NAME=\"Qubes OS\"\\nID=qubes\\nVERSION_ID=4.3\\n' | sudo tee {mnt}/etc/os-release >/dev/null")

def build_images():
    os.chdir(W)
    if not os.path.exists("xen-4.19.6"):
        run("gzip -dc xen-4.19.6.gz > xen-4.19.6")
    with open("init.c", "w") as f:
        f.write(INIT_C)
    run('gcc -static -Os -DWHICH_DISK=\\"ENCRYPTED_PRIMARY_DISK_MOUNTED\\" init.c -o init-primary')
    run('gcc -static -Os -DWHICH_DISK=\\"UNENCRYPTED_SECONDARY_DISK_MOUNTED\\" init.c -o init-secondary')

    subprocess.run("sudo vgchange -an qubes_dom0 2>/dev/null || true", shell=True)
    subprocess.run("sudo cryptsetup close l01_crypt 2>/dev/null || true", shell=True)

    # 1. Build encrypted primary disk (LUKS2 UUID matching initramfs crypttab)
    run("rm -f primary-luks.img && truncate -s 256M primary-luks.img")
    lo1 = subprocess.check_output("sudo losetup -f --show primary-luks.img", shell=True, text=True).strip()
    pvid = ""
    try:
        run(f"printf '%s' '{PASS}' | sudo cryptsetup luksFormat --type luks2 --uuid {LUKS_UUID} --pbkdf pbkdf2 --pbkdf-force-iterations 1000 --batch-mode {lo1} -")
        run(f"printf '%s' '{PASS}' | sudo cryptsetup open {lo1} l01_crypt -")
        run("sudo pvcreate -ff -y --norestorefile --uuid s6wpbX-BH5x-KBB0-uo2Z-0kza-VPuA-IKTcIL /dev/mapper/l01_crypt")
        pvid = subprocess.check_output("sudo pvs --noheadings -o pv_uuid /dev/mapper/l01_crypt", shell=True, text=True).strip().replace("-", "")
        run("sudo vgcreate qubes_dom0 /dev/mapper/l01_crypt")
        run("sudo lvcreate -L 128M -n root qubes_dom0")
        run("sudo lvcreate -L 32M -n swap qubes_dom0")
        run("sudo mkfs.ext4 -q /dev/qubes_dom0/root")
        run("sudo mkswap /dev/qubes_dom0/swap >/dev/null")
        os.makedirs("mnt1", exist_ok=True)
        run("sudo mount /dev/qubes_dom0/root mnt1")
        populate_rootfs("mnt1", "init-primary")
        run("sudo umount mnt1")
    finally:
        subprocess.run("sudo vgchange -an qubes_dom0", shell=True)
        subprocess.run("sudo cryptsetup close l01_crypt", shell=True)
        subprocess.run(f"sudo losetup -d {lo1}", shell=True)

    print("PVID:", pvid, flush=True)

    # 2. Build unencrypted secondary disk with same VG/LV names (qubes_dom0/root, qubes_dom0/swap)
    run("rm -f secondary-unenc.img && truncate -s 256M secondary-unenc.img")
    lo2 = subprocess.check_output("sudo losetup -f --show secondary-unenc.img", shell=True, text=True).strip()
    try:
        run(f"sudo pvcreate -ff -y {lo2}")
        run(f"sudo vgcreate qubes_dom0 {lo2}")
        run("sudo lvcreate -L 128M -n root qubes_dom0")
        run("sudo lvcreate -L 32M -n swap qubes_dom0")
        run("sudo mkfs.ext4 -q /dev/qubes_dom0/root")
        run("sudo mkswap /dev/qubes_dom0/swap >/dev/null")
        os.makedirs("mnt2", exist_ok=True)
        run("sudo mount /dev/qubes_dom0/root mnt2")
        populate_rootfs("mnt2", "init-secondary")
        run("sudo umount mnt2")
    finally:
        subprocess.run("sudo vgchange -an qubes_dom0", shell=True)
        subprocess.run(f"sudo losetup -d {lo2}", shell=True)

def boot_case(tag, initramfs, extra_qemu_args, usb_cmdline="rd.qubes.hide_all_usb", wait_before_pass=12.0):
    os.chdir(W)
    sock_path = os.path.join(W, f"serial-{tag}.sock")
    log_path = os.path.join(W, f"serial-{tag}.log")
    if os.path.exists(sock_path):
        os.unlink(sock_path)

    dom0_args = (
        f"root=/dev/mapper/qubes_dom0-root ro "
        f"rd.luks.uuid=luks-{LUKS_UUID} "
        f"rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap "
        f"rd.plymouth=0 plymouth.enable=0 rd.info systemd.log_level=info console=hvc0 {usb_cmdline}"
    )
    cmd = [
        "qemu-system-x86_64",
        "-name", f"jq15-u9-l01-{tag}",
        "-machine", "q35,kernel-irqchip=split,accel=kvm",
        "-cpu", "host,+vmx",
        "-smp", "2",
        "-m", "3072",
        "-vga", "none",
        "-kernel", os.path.join(W, "xen-4.19.6"),
        "-append", "console=com1 com1=115200,8n1 dom0_mem=2048M smt=off",
        "-initrd", f"{W}/vmlinuz-6.18.66-2.qubes.fc41.x86_64 {dom0_args},{initramfs}",
        "-device", "virtio-scsi-pci,id=scsi0",
        *extra_qemu_args,
        "-net", "none",
        "-display", "none",
        "-no-reboot",
        "-serial", f"unix:{sock_path},server=on,wait=off",
    ]
    print(f"\n=== STARTING CASE: {tag} ===", flush=True)
    proc = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    for _ in range(50):
        if os.path.exists(sock_path):
            break
        time.sleep(0.1)

    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.connect(sock_path)
    s.settimeout(0.5)

    buf = bytearray()
    prompt_seen_at = None
    pass_sent = False
    t0 = time.time()

    with open(log_path, "wb") as lf:
        while proc.poll() is None and (time.time() - t0) < 75:
            try:
                chunk = s.recv(4096)
                if chunk:
                    buf.extend(chunk)
                    lf.write(chunk)
                    lf.flush()
            except socket.timeout:
                pass

            text = buf.decode("utf-8", errors="replace")
            if prompt_seen_at is None and "Please enter passphrase" in text:
                prompt_seen_at = time.time()
                print(f"[{tag}] LUKS prompt seen at +{prompt_seen_at - t0:.1f}s; waiting {wait_before_pass}s before entering passphrase...", flush=True)

            if not pass_sent and prompt_seen_at is not None and (time.time() - prompt_seen_at) >= wait_before_pass:
                if "L01-INIT-RESULT:" not in text:
                    print(f"[{tag}] Sending real LUKS passphrase...", flush=True)
                    s.sendall((PASS + "\n").encode())
                    pass_sent = True

    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            proc.kill()
    s.close()

    text = buf.decode("utf-8", errors="replace")
    print(f"=== CASE {tag} SUMMARY (elapsed {time.time() - t0:.1f}s, pass_sent={pass_sent}) ===", flush=True)
    for line in text.splitlines():
        if any(k in line for k in (
            "Kernel command line:", "Please enter passphrase", "Scanning devices", "EXT4-fs", "Volume group", "devices file", "Cannot process", "cryptsetup@",
            "L01-INIT-RESULT:", "L01-MAPPER:", "USB1-AUTHORIZED-DEFAULT:",
            "Restricting USB", "usbguard", "ConditionKernelCommandLine", "xhci_hcd"
        )):
            print("  ", line.strip(), flush=True)

if __name__ == "__main__":
    print("host:", os.uname().nodename, "boot_id:", open("/proc/sys/kernel/random/boot_id").read().strip(), flush=True)
    build_images()
    stock_initrd = f"{W}/initramfs-6.18.66-2.qubes.fc41.x86_64.img"
    fixed_initrd = f"{W}/initramfs-patched.img"
    two = [
        "-drive", f"file={W}/primary-luks.img,format=raw,if=none,id=hd0,snapshot=on",
        "-device", "scsi-hd,bus=scsi0.0,scsi-id=0,drive=hd0",
        "-drive", f"file={W}/secondary-unenc.img,format=raw,if=none,id=hd1,snapshot=on",
        "-device", "scsi-hd,bus=scsi0.0,scsi-id=1,drive=hd1",
    ]
    one = two[:4]
    boot_case("A-before-stock-two-disks", stock_initrd, two, wait_before_pass=12.0)
    boot_case("B-after-patched-two-disks", fixed_initrd, two, wait_before_pass=12.0)
    boot_case("C-regression-patched-single-disk", fixed_initrd, one, wait_before_pass=3.0)
