#!/usr/bin/python3
"""Boot the Qubes OS installer in QEMU/KVM and keep its serial console.

Xen is loaded as the multiboot kernel, the installer kernel and initrd as its
modules, with the dom0 kernel arguments given on the command line. This is the
boot the ISO's GRUB entries do, without GRUB. The run ends when QEMU exits, when
a stop pattern has been on the console for --settle seconds, or at --timeout.
"""
import argparse
import json
import os
import re
import socket
import subprocess
import sys
import time

XEN_ARGS = "console=com1 com1=115200,8n1 smt=off"


def parse():
    ap = argparse.ArgumentParser()
    ap.add_argument("--name", required=True)
    ap.add_argument("--dir", required=True, help="run directory (serial.log, run.info, qemu.out)")
    ap.add_argument("--xen", required=True)
    ap.add_argument("--kernel", required=True)
    ap.add_argument("--initrd", required=True)
    ap.add_argument("--args", required=True, help="dom0 kernel arguments")
    ap.add_argument("--iso", required=True)
    ap.add_argument("--scsi", action="append", default=[], help="path[:rw] of a SCSI disk, in order (sda, sdb, ...)")
    ap.add_argument("--usb", action="append", default=[], help="path of a read-only USB stick image")
    ap.add_argument("--nvme", help="path of a writable qcow2 image, attached as the only NVMe disk")
    ap.add_argument("--screendump", help="write the VGA screen to this PPM file when the run ends")
    ap.add_argument("--stop", action="append", default=[], help="console regex that ends the run")
    ap.add_argument("--settle", type=int, default=40)
    ap.add_argument("--timeout", type=int, default=420)
    ap.add_argument("--mem", default="6144")
    ap.add_argument("--smp", default="4")
    return ap.parse_args()


def screendump(qmp_path, ppm_path):
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as qmp:
        qmp.settimeout(10)
        qmp.connect(qmp_path)
        qmp.recv(4096)
        for command in ({"execute": "qmp_capabilities"}, {"execute": "screendump", "arguments": {"filename": ppm_path}}):
            qmp.sendall(json.dumps(command).encode() + b"\n")
            qmp.recv(4096)


def main():
    a = parse()
    os.makedirs(a.dir, exist_ok=True)
    serial = os.path.join(a.dir, "serial.log")
    for stale in (serial, os.path.join(a.dir, "qemu.pid")):
        if os.path.exists(stale):
            os.unlink(stale)
    cmd = [
        "qemu-system-x86_64", "-name", a.name, "-no-user-config", "-nodefaults",
        "-machine", "q35,kernel-irqchip=split,accel=kvm", "-cpu", "host,+vmx", "-smp", a.smp, "-m", a.mem,
        "-kernel", a.xen, "-append", XEN_ARGS, "-initrd", "%s %s,%s" % (a.kernel, a.args, a.initrd),
        "-device", "virtio-scsi-pci,id=scsi0",
        "-drive", "file=%s,format=raw,media=cdrom,readonly=on,if=none,id=cd0" % a.iso, "-device", "ide-cd,drive=cd0",
        "-net", "none", "-no-reboot", "-display", "none", "-vga", "std",
        "-serial", "file:" + serial, "-pidfile", os.path.join(a.dir, "qemu.pid"),
    ]
    for i, spec in enumerate(a.scsi):
        path, _, mode = spec.partition(":")
        fmt = "qcow2" if path.endswith(".qcow2") else "raw"
        ro = "" if mode == "rw" else ",readonly=on"
        cache = ",cache=unsafe,discard=unmap" if mode == "rw" else ""
        cmd += ["-drive", "file=%s,format=%s,if=none,id=hd%d%s%s" % (path, fmt, i, ro, cache),
                "-device", "scsi-hd,bus=scsi0.0,drive=hd%d,lun=%d" % (i, i)]
    if a.nvme:
        cmd += ["-drive", "file=%s,format=qcow2,if=none,id=target,cache=unsafe,discard=unmap" % a.nvme,
                "-device", "nvme,drive=target,serial=installtarget"]
    qmp_path = os.path.join(a.dir, "qmp.sock")
    if a.screendump:
        cmd += ["-qmp", "unix:%s,server=on,wait=off" % qmp_path]
    if a.usb:
        cmd += ["-device", "qemu-xhci,id=xhci"]
    for i, path in enumerate(a.usb):
        cmd += ["-drive", "if=none,id=stick%d,file=%s,format=raw,readonly=on" % (i, path),
                "-device", "usb-storage,bus=xhci.0,drive=stick%d,removable=on" % i]
    with open(os.path.join(a.dir, "run.info"), "w") as info:
        info.write("name=%s\nhost=%s\nhost_boot_id=%s\nstart=%s\ndom0_args=%s\nxen_args=%s\ncommand=%s\n" % (
            a.name, os.uname().nodename, open("/proc/sys/kernel/random/boot_id").read().strip(),
            time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), a.args, XEN_ARGS, " ".join(cmd)))
    proc = subprocess.Popen(cmd, stdout=open(os.path.join(a.dir, "qemu.out"), "w"), stderr=subprocess.STDOUT)
    start, matched_at, reason = time.time(), None, "timeout"
    patterns = [re.compile(p) for p in a.stop]
    while time.time() - start < a.timeout:
        time.sleep(2)
        if proc.poll() is not None:
            reason = "qemu exited %d" % proc.returncode
            break
        if matched_at is None and patterns and os.path.exists(serial):
            text = open(serial, errors="replace").read()
            if any(p.search(text) for p in patterns):
                matched_at = time.time()
        if matched_at is not None and time.time() - matched_at >= a.settle:
            reason = "stop pattern seen, %d s settle" % a.settle
            break
    if a.screendump and proc.poll() is None:
        screendump(qmp_path, a.screendump)
    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            proc.kill()
    with open(os.path.join(a.dir, "run.info"), "a") as info:
        info.write("end=%s\nended_by=%s\nseconds=%d\n" % (
            time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), reason, time.time() - start))
    print("%s: %s after %d s" % (a.name, reason, time.time() - start))
    return 0


if __name__ == "__main__":
    sys.exit(main())
