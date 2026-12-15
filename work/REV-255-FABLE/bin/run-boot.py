#!/usr/bin/env python3
"""Boot Xen, a dom0 kernel and one initramfs image in a small KVM machine with
the given test disks, type the LUKS passphrase on the serial console some
seconds after each prompt, and report which root filesystem's init ran.

usage: run-boot.py <workdir> <name> <image> <timeout s> <dom0 options> <disk>...
The root is the LV qubes_dom0/root unless <dom0 options> has its own root=.
An <image> ending in .efi is a unified Xen image: OVMF starts it from the UEFI
shell as "uki.efi -- <Xen options> -- <dom0 options>", the form in which Xen
4.19's EFI loader takes both command lines. Any other <image> is an initramfs,
loaded with Xen and the kernel by QEMU's multiboot.
Prints one line "RESULT <name> <what ran>" and keeps the serial console in
<workdir>/logs/boot-<name>.console.txt.
"""
import hashlib
import os
import re
import select
import shutil
import socket
import subprocess
import sys
import time

work, name, image, limit, options = sys.argv[1:6]
disks = sys.argv[6:]
limit = float(limit)
run = os.path.join(work, "run", name)
os.makedirs(run, exist_ok=True)
sock_path = os.path.join(run, "com1.sock")
log_path = os.path.join(work, "logs", "boot-%s.console.txt" % name)
for stale in (sock_path, log_path):
    if os.path.exists(stale):
        os.unlink(stale)

if "root=" in options:
    root_options = options
else:
    root_options = (
        "root=/dev/mapper/qubes_dom0-root ro %s rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap" % options
    )
dom0_cmdline = "%s rd.plymouth=0 plymouth.enable=0 console=hvc0 rd.qubes.hide_all_usb" % root_options
xen_cmdline = "console=com1 com1=115200,8n1 loglvl=all guest_loglvl=all dom0_mem=3072M,max:3072M smt=off noreboot"
qemu = [
    "nice", "-n", "19", "qemu-system-x86_64", "-name", "pr255-direct-boot",
    "-cpu", "host", "-smp", "2", "-m", "4096",
    "-device", "virtio-scsi-pci,id=scsi0",
    "-chardev", "socket,id=ser0,path=%s,server=on,wait=off" % sock_path, "-serial", "chardev:ser0",
    "-display", "none", "-no-reboot", "-net", "none",
]
if image.endswith(".efi"):
    esp = os.path.join(run, "esp")
    shutil.rmtree(esp, ignore_errors=True)
    os.makedirs(esp)
    os.link(image, os.path.join(esp, "uki.efi"))
    with open(os.path.join(esp, "startup.nsh"), "w", newline="\r\n") as script:
        script.write("fs0:\\uki.efi -- %s -- %s\n" % (xen_cmdline, dom0_cmdline))
    firmware_vars = os.path.join(run, "OVMF_VARS.fd")
    shutil.copy("/usr/share/OVMF/OVMF_VARS_4M.fd", firmware_vars)
    qemu += [
        "-machine", "q35,accel=kvm", "-global", "ICH9-LPC.disable_s3=1",
        "-drive", "if=pflash,format=raw,unit=0,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd",
        "-drive", "if=pflash,format=raw,unit=1,file=%s" % firmware_vars,
        "-drive", "file=fat:rw:%s,format=raw,if=none,id=esp" % esp,
        "-device", "virtio-blk-pci,drive=esp,bootindex=1",
    ]
else:
    if "," in dom0_cmdline or "," in image:
        sys.exit("a comma would split QEMU's multiboot module list")
    qemu += [
        "-machine", "q35,accel=kvm",
        "-kernel", os.path.join(work, "boot", "xen"),
        "-append", xen_cmdline,
        "-initrd", "%s %s,%s" % (os.path.join(work, "boot", "vmlinuz"), dom0_cmdline, image),
    ]
for index, disk in enumerate(disks):
    qemu += [
        "-drive", "file=%s,format=qcow2,if=none,id=hd%d,snapshot=on" % (disk, index),
        "-device", "scsi-hd,bus=scsi0.0,scsi-id=%d,lun=0,drive=hd%d" % (index, index),
    ]

start = time.time()
print("## boot %s kvm_host_boot_id=%s date=%s" % (
    name, open("/proc/sys/kernel/random/boot_id").read().strip(),
    time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())), flush=True)
with open(image, "rb") as image_file:
    print("image: %s sha256 %s" % (os.path.basename(image), hashlib.file_digest(image_file, "sha256").hexdigest()))
print("disks: %s" % " ".join(os.path.basename(d) for d in disks))
print("dom0 command line: %s" % dom0_cmdline, flush=True)
machine = subprocess.Popen(qemu, stdin=subprocess.DEVNULL)
serial = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
for _ in range(100):
    try:
        serial.connect(sock_path)
        break
    except OSError:
        time.sleep(0.1)
else:
    machine.kill()
    sys.exit("no serial socket")

console = b""
prompts_answered = 0
answer_at = None
result = None
with open(log_path, "wb") as log:
    while time.time() - start < limit:
        readable, _, _ = select.select([serial], [], [], 1.0)
        if readable:
            chunk = serial.recv(65536)
            if not chunk:
                break
            console += chunk
            log.write(chunk)
            log.flush()
        found = re.search(rb"TEST-INIT: running as init from ([^\r\n]+)", console)
        if found and b"TEST-INIT: done" in console:
            result = found.group(1).decode(errors="replace")
            break
        prompts = console.count(b"Please enter passphrase")
        if prompts > prompts_answered and answer_at is None:
            answer_at = time.time() + (12 if prompts_answered == 0 else 3)
            print("passphrase prompt %d seen at +%ds" % (prompts, time.time() - start), flush=True)
        if answer_at is not None and time.time() >= answer_at:
            print("typing the passphrase at +%ds" % (time.time() - start), flush=True)
            serial.sendall(b"test-passphrase\n")
            prompts_answered = prompts
            answer_at = None
        if machine.poll() is not None:
            break
    deadline = time.time() + 20
    while machine.poll() is None and time.time() < deadline:
        readable, _, _ = select.select([serial], [], [], 1.0)
        if readable:
            chunk = serial.recv(65536)
            if not chunk:
                break
            console += chunk
            log.write(chunk)
if machine.poll() is None:
    machine.kill()
    machine.wait()
serial.close()

text = console.decode(errors="replace").replace("\r", "")
wanted = re.compile(
    r"Kernel command line|Limiting LVM|Scanning devices|Volume group|Cannot process|lvm\.conf filter|has PVID|"
    r"Please enter passphrase|Finished systemd-cryptsetup|EXT4-fs \(dm-|BTRFS info.*first mount|TEST-INIT|Could not boot|"
    r"dracut-initqueue.*timeout|initqueue/finished/devexists|Init\. ramdisk|Xen version|"
    r"Using builtin config|EFI loader|conflicts with E820|Shell> fs0"
)
print("== console lines")
seen = set()
for line in text.split("\n"):
    line = re.sub(r"\x1b\[[0-9;]*[A-Za-z]", "", line).strip()
    key = re.sub(r"^\[ *[0-9.]+\] |\[[0-9]+\]", "", line)
    if wanted.search(line) and key not in seen:
        seen.add(key)
        print("   " + line[:400])
if result is None:
    result = "NO ROOT within %d s" % limit
print("RESULT %s %s (after %d s)" % (name, result, time.time() - start), flush=True)
