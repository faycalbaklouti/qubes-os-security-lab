#!/usr/bin/env python3
import argparse
import os
import re
import sys
import time

import pexpect

LIVE = os.path.dirname(os.path.abspath(__file__))
ap = argparse.ArgumentParser()
ap.add_argument("arm")
ap.add_argument("initrd")
ap.add_argument("--no-check", action="store_true")
ap.add_argument("--timeout", type=int, default=2400)
args = ap.parse_args()

cmdline = " ".join(
    ["console=ttyS0", "inst.repo=hd:LABEL=QUBES-R4-3-2-X86-64"]
    + ([] if args.no_check else ["rd.live.check"])
    + ["rd.break=pre-pivot", "plymouth.enable=0", "rd.plymouth=0", "rd.retry=900"]
)
cmd = [
    "qemu-system-x86_64", "-machine", "q35,accel=tcg", "-cpu", "max", "-smp", "4", "-m", "5120",
    "-nographic", "-no-reboot", "-snapshot",
    "-kernel", f"{LIVE}/vmlinuz", "-initrd", args.initrd, "-append", cmdline,
    "-drive", f"file={LIVE}/stray-btrfs.img,format=raw,if=none,id=stray",
    "-device", "nvme,drive=stray,serial=stray0",
    "-drive", f"file={LIVE}/Qubes-R4.3.2-x86_64.iso,format=raw,if=none,id=stick",
    "-device", "qemu-xhci,id=xhci", "-device", "usb-storage,bus=xhci.0,drive=stick",
]

DUMP = (
    "echo @@ST''ART@@; "
    "echo '--- device the stage2 image came from (/run/initramfs/livedev)'; readlink /run/initramfs/livedev; "
    "echo '--- /dev/root'; ls -l /dev/root; "
    "echo '--- installation source mounts'; grep -E ' /run/install/(repo|isodir) ' /proc/mounts; "
    "echo '--- block devices'; blkid; "
    "echo '--- /updates'; ls -laR /updates 2>&1; "
    "echo '--- boot error report (/run/anaconda/initrd_errors.txt)'; cat /run/anaconda/initrd_errors.txt 2>&1; "
    "echo '--- initramfs journal lines'; journalctl -b -o cat 2>/dev/null | grep -iE 'anaconda|media check|checkisomd5|ignoring /dev'; "
    "echo @@EN''D@@"
)

print(f"[{args.arm}] cmdline: {cmdline}", flush=True)
t0 = time.time()
log = open(f"{LIVE}/{args.arm}.serial.log", "w")
child = pexpect.spawn(cmd[0], cmd[1:], encoding="utf-8", codec_errors="replace", timeout=args.timeout)
child.logfile_read = log
child.expect("Press Enter for maintenance")
print(f"[{args.arm}] maintenance prompt after {time.time() - t0:.0f}s", flush=True)
time.sleep(1)
child.send("\r")
child.expect(r"sh-5\.2# ", timeout=120)
child.sendline(DUMP)
child.expect(r"@@START@@\r*\n", timeout=120)
child.expect(r"@@END@@\r*\n", timeout=300)
dump = re.sub(r"\x1b\[[?0-9;]*[a-zA-Z]", "", child.before).replace("\r", "")
with open(f"{LIVE}/{args.arm}.dump.txt", "w") as out:
    out.write(dump)
print(f"[{args.arm}] LIVE_DONE arm={args.arm} elapsed={time.time() - t0:.0f}s", flush=True)
child.terminate(force=True)
log.close()
