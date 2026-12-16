#!/usr/bin/python3
"""First boot of an installed system for QubesOS/qubes-anaconda#42: fbfirst.py <arm> [folder] [cpu model]

The VM firmware (SeaBIOS) does not start from the NVMe disk the system was installed on. So this
loads the installed system's own Xen, dom0 kernel and initramfs from its /boot partition, with the
arguments of the default entry in its grub.cfg. That is what its GRUB would do. One argument is
changed: Xen's console=none becomes console=com1, so that the consoles reach the serial log.
The VM keeps running; fbdrive.py sends keyboard and pointer input and takes screenshots.

The CPU model needs +invtsc. Without an invariant TSC in the VM, the kernel of an HVM qube (sys-net,
sys-usb) stalls while it sets up its interrupt controller, and the qube never answers qrexec.
"""
import os
import re
import subprocess
import sys
import time

LAB = os.path.dirname(os.path.abspath(__file__))
arm = sys.argv[1]
sub = sys.argv[2] if len(sys.argv) > 2 else "first"
cpu = sys.argv[3] if len(sys.argv) > 3 else "host,+vmx,+invtsc"
run = os.path.join(LAB, "runsfb", arm)
boot = os.path.join(run, "bootpart")
first = os.path.join(run, sub)
target = os.path.join(run, "target.qcow2")
os.makedirs(boot, exist_ok=True)
os.makedirs(first, exist_ok=True)


def sh(*cmd):
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


raw = os.path.join(boot, "boot.raw")
if not os.path.exists(raw):
    sh("qemu-img", "dd", "-U", "-f", "qcow2", "-O", "raw", "bs=1M", "skip=2", "count=2048", "if=" + target, "of=" + raw)
sh("debugfs", "-R", "dump /grub2/grub.cfg %s/grub.cfg" % boot, raw)
cfg = open(os.path.join(boot, "grub.cfg")).read()
entry = cfg[cfg.index("menuentry 'Qubes, with Xen hypervisor'"):]
xen_file, xen_args = re.search(r"^\s*multiboot2\s+/(\S+)\s+placeholder\s+(.*)$", entry, re.M).groups()
kernel_file, kernel_args = re.search(r"^\s*module2\s+/(vmlinuz\S+)\s+placeholder\s+(.*)$", entry, re.M).groups()
initrd_file = re.search(r"^\s*module2\s+--nounzip\s+/(\S+)", entry, re.M).group(1)
grub_xen_args = " ".join(xen_args.replace("${xen_rm_opts}", "").split())
kernel_args = " ".join(kernel_args.split())
for name in (xen_file, kernel_file, initrd_file):
    sh("debugfs", "-R", "dump /%s %s/%s" % (name, boot, name), raw)
os.unlink(raw)
xen = os.path.join(boot, xen_file)
if xen.endswith(".gz"):
    sh("gunzip", "-k", "-f", xen)
    xen = xen[:-3]
used_xen_args = grub_xen_args.replace("console=none", "console=com1 com1=115200,8n1")

while True:
    ok = subprocess.run(["sh", "lab-capacity.sh", "14"], capture_output=True).returncode == 0
    free_gb = os.statvfs(LAB).f_bavail * os.statvfs(LAB).f_frsize // 2**30
    if ok and free_gb >= 45:
        break
    print("%s waiting for a lab slot (or 45G free disk)" % time.strftime("%H:%M:%S", time.gmtime()), flush=True)
    time.sleep(5)

data = os.path.join(run, "data.img")
subprocess.run(["cp", os.path.join(LAB, "media", "fbdata.img"), data], check=True)
for stale in ("qmp.sock", "qemu.pid", "serial.log"):
    path = os.path.join(first, stale)
    if os.path.exists(path):
        os.unlink(path)
name = "qubes-fb-%s-%s" % (arm, sub)
cmd = [
    "qemu-system-x86_64", "-name", name, "-no-user-config", "-nodefaults",
    "-machine", "q35,kernel-irqchip=split,accel=kvm", "-cpu", cpu, "-smp", "8", "-m", "12288",
    "-kernel", xen, "-append", used_xen_args,
    "-initrd", "%s %s,%s" % (os.path.join(boot, kernel_file), kernel_args, os.path.join(boot, initrd_file)),
    "-drive", "file=%s,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap" % target,
    "-device", "nvme,drive=target,serial=installtarget",
    "-device", "virtio-scsi-pci,id=scsi0",
    "-drive", "file=%s,format=raw,if=none,id=hd0" % data, "-device", "scsi-hd,bus=scsi0.0,drive=hd0",
    "-device", "virtio-tablet-pci",
    "-net", "none", "-display", "none", "-vga", "std",
    "-serial", "file:" + os.path.join(first, "serial.log"),
    "-qmp", "unix:%s,server=on,wait=off" % os.path.join(first, "qmp.sock"),
    "-pidfile", os.path.join(first, "qemu.pid"), "-daemonize",
]
with open(os.path.join(first, "run.info"), "w") as info:
    info.write("name=%s\nhost=%s\nhost_boot_id=%s\nksm_run=%s\nstart=%s\n" % (
        name, os.uname().nodename, open("/proc/sys/kernel/random/boot_id").read().strip(),
        open("/sys/kernel/mm/ksm/run").read().strip(), time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())))
    info.write("grub_default_entry_xen=/%s %s\n" % (xen_file, grub_xen_args))
    info.write("grub_default_entry_kernel=/%s %s\n" % (kernel_file, kernel_args))
    info.write("grub_default_entry_initrd=/%s\n" % initrd_file)
    info.write("xen_args_used=%s\n" % used_xen_args)
    info.write("command=%s\n" % " ".join(cmd))
subprocess.run(cmd, check=True)
print("FB42-FIRSTBOOT-STARTED %s pid %s" % (arm, open(os.path.join(first, "qemu.pid")).read().strip()), flush=True)
