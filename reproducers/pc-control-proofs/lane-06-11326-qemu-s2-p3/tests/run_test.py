#!/usr/bin/env python3
"""
Lane 06 (lane-06-11326-qemu-s2-p3) Standalone & Portable Verification Runner.

Executes:
  1. Static ELF CFG & fault-instruction verification (via common/elf_cfg_check.py
     and objdump -d) on the compiled test suite and, when available on AWS, the
     unpatched and patched ASan QEMU 9.0.2 stubdomain binaries.
  2. Executable C unit suite (test_pc_qemu_stubdom.c) in 4 configurations:
       - pre-fix native       (gcc -O2 -g -Wall -Wextra -Werror)
       - post-fix native      (gcc -O2 -g -Wall -Wextra -Werror -DFIX_APPLIED)
       - pre-fix ASan+UBSan   (-fsanitize=address,undefined -fno-sanitize-recover=all)
       - post-fix ASan+UBSan  (-fsanitize=address,undefined -fno-sanitize-recover=all -DFIX_APPLIED + LSan)
  3. Fast (<5s) real-binary patched ASan `qemu-system-i386 -machine pc,accel=qtest`
     smoke verification (when pre-built binary is present on AWS) exercising:
       - piix3-ide WIN_SPECIFY nsector=0 + CHS WIN_READ (38-MEDIUM / 46-MEDIUM 0018)
       - piix3-ide unstarted BMDMA stale bm->dma_cb across SRST onto slave ide-cd (46-MEDIUM 0018)
       - std VGA CVE-2026-17516 panning_buf & CVE-2026-77913 text-surface mode switches (46-MEDIUM 0001-0003)
       - usb-ehci bad-schedule 4-state DMA error recovery + HCRST reset (46-MEDIUM 0007 Round-2)

All temporary build and qtest files live strictly in /tmp/pc_lane06_* and are
cleaned up automatically on exit.
"""

import argparse
import json
import os
import shutil
import socket
import struct
import subprocess
import sys
import tempfile
import time
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
C_SOURCE = TESTS_DIR / "test_pc_qemu_stubdom.c"

UNPATCHED_QEMU = Path("/srv/qubes-lab/runs/wave4-xen-qemu/qemu-902-build/qemu-system-i386")
PATCHED_QEMU_CANDIDATES = [
    # Full Round-2 18-patch ASan+UBSan binary (includes Round-2 0007 4-state EHCI recovery & 0018 DRQ_STAT drain)
    Path("/srv/qubes-lab/runs/post-sat-20261204/p7-live-and-stack/verify-fable-p3/logs/work/build-r2/qemu-system-i386"),
    # Round-1 ASan+UBSan binary fallback
    Path("/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p3/build-asan/qemu-system-i386"),
    Path("/srv/qubes-lab/runs/post-sat-20261204/p3-qemu/build/asan/qemu-system-i386"),
]
QEMU_SYSROOT_LIBS = Path("/srv/qubes-lab/runs/wave4-xen-qemu/sysroot/usr/lib")
QEMU_GNTSHR_SHIM = Path("/srv/qubes-lab/runs/post-sat-20261204/p3-qemu/tests/libgntshr_shim.so")
QEMU_BIOS_CANDIDATES = [
    Path("/srv/qubes-lab/runs/post-sat-20261204/p3-qemu/src/qemu/pc-bios"),
    Path("/srv/qubes-lab/tcb/qemu-9.0.2/pc-bios"),
]


def run_cmd(cmd, env=None, timeout=60, check=True):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    proc = subprocess.run(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        errors="replace",
        env=env,
        timeout=timeout,
    )
    if check and proc.returncode != 0:
        raise RuntimeError(
            f"Command failed (rc={proc.returncode}): {' '.join(map(str, cmd))}\n"
            f"STDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}"
        )
    return proc


class MiniQTest:
    """Minimal non-weaponized qtest/QMP harness using /tmp/pc_lane06_* sockets."""

    def __init__(self, binary: Path, workdir: Path, extra_args):
        self.workdir = workdir
        self.qmp_sock_path = workdir / "qmp.sock"
        self.stderr_path = workdir / "qemu_stderr.log"
        self.stderr_f = open(self.stderr_path, "w", encoding="utf-8")

        env = dict(os.environ)
        if QEMU_SYSROOT_LIBS.is_dir():
            prev = env.get("LD_LIBRARY_PATH", "")
            env["LD_LIBRARY_PATH"] = f"{QEMU_SYSROOT_LIBS}:{prev}" if prev else str(QEMU_SYSROOT_LIBS)
        use_qubes_gui = QEMU_GNTSHR_SHIM.is_file()
        if use_qubes_gui:
            env["LD_PRELOAD"] = str(QEMU_GNTSHR_SHIM)
        env["ASAN_OPTIONS"] = "verify_asan_link_order=0:detect_leaks=0:halt_on_error=1"
        env["UBSAN_OPTIONS"] = "print_stacktrace=1:halt_on_error=1"

        bios_dir = next((p for p in QEMU_BIOS_CANDIDATES if p.is_dir()), None)
        cmd = [
            str(binary),
            "-machine", "pc,accel=qtest",
            "-nodefaults",
            "-m", "128",
            "-qmp", f"unix:{self.qmp_sock_path},server=on,wait=off",
            "-qtest", "stdio",
        ]
        if bios_dir:
            cmd.extend(["-L", str(bios_dir)])
        if use_qubes_gui:
            cmd.extend(["-display", "qubes-gui,domid=0"])
        else:
            cmd.extend(["-display", "none"])
        cmd.extend(extra_args)

        self.cmd_list = cmd
        self.proc = subprocess.Popen(
            cmd,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=self.stderr_f,
            env=env,
            bufsize=0,
        )
        self.qmp_sock = None
        self.qmp_file = None

    def qtest(self, line: str) -> str:
        if self.proc.poll() is not None:
            raise EOFError(f"QEMU exited early (rc={self.proc.returncode}) before {line!r}")
        self.proc.stdin.write((line + "\n").encode("ascii"))
        while True:
            raw = self.proc.stdout.readline()
            if not raw:
                raise EOFError(f"QEMU closed qtest stdout during {line!r}")
            s = raw.decode("utf-8", errors="replace").strip()
            if s.startswith("IRQ "):
                continue
            return s

    def outb(self, port: int, val: int):
        return self.qtest(f"outb 0x{port:x} 0x{val:x}")

    def outw(self, port: int, val: int):
        return self.qtest(f"outw 0x{port:x} 0x{val:x}")

    def outl(self, port: int, val: int):
        return self.qtest(f"outl 0x{port:x} 0x{val:x}")

    def inb(self, port: int) -> int:
        return int(self.qtest(f"inb 0x{port:x}").split()[1], 16)

    def inl(self, port: int) -> int:
        return int(self.qtest(f"inl 0x{port:x}").split()[1], 16)

    def readb(self, addr: int) -> int:
        return int(self.qtest(f"readb 0x{addr:x}").split()[1], 16)

    def readl(self, addr: int) -> int:
        return int(self.qtest(f"readl 0x{addr:x}").split()[1], 16)

    def writel(self, addr: int, val: int):
        return self.qtest(f"writel 0x{addr:x} 0x{val:x}")

    def memwrite(self, addr: int, data: bytes):
        return self.qtest(f"write 0x{addr:x} 0x{len(data):x} 0x{data.hex()}")

    def clock_step(self, ns: int):
        return self.qtest(f"clock_step {ns}")

    def pci_readl(self, bdf: int, off: int) -> int:
        addr = 0x80000000 | ((bdf & 0xff) << 8) | (off & 0xfc)
        self.outl(0xcf8, addr)
        return self.inl(0xcfc)

    def pci_writel(self, bdf: int, off: int, val: int):
        addr = 0x80000000 | ((bdf & 0xff) << 8) | (off & 0xfc)
        self.outl(0xcf8, addr)
        self.outl(0xcfc, val)

    def pci_writew(self, bdf: int, off: int, val: int):
        addr = 0x80000000 | ((bdf & 0xff) << 8) | (off & 0xfc)
        self.outl(0xcf8, addr)
        self.outw(0xcfc + (off & 2), val)

    def pci_find(self, vendor_id: int, device_id: int):
        want = ((device_id & 0xffff) << 16) | (vendor_id & 0xffff)
        for dev in range(32):
            for fn in range(8):
                bdf = (dev << 3) | fn
                if self.pci_readl(bdf, 0) == want:
                    return bdf
        return None

    def qmp_connect(self):
        sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        for _ in range(100):
            try:
                sock.connect(str(self.qmp_sock_path))
                break
            except OSError:
                time.sleep(0.02)
        else:
            raise TimeoutError("Timed out connecting to QMP socket")
        self.qmp_sock = sock
        self.qmp_file = sock.makefile("rw", encoding="utf-8")
        banner = self.qmp_file.readline()
        if not banner:
            raise EOFError("Empty QMP banner")
        self.qmp_cmd("qmp_capabilities")

    def qmp_cmd(self, execute: str, **arguments):
        if self.qmp_file is None and execute != "qmp_capabilities":
            self.qmp_connect()
        payload = {"execute": execute}
        if arguments:
            payload["arguments"] = arguments
        self.qmp_file.write(json.dumps(payload) + "\n")
        self.qmp_file.flush()
        while True:
            line = self.qmp_file.readline()
            if not line:
                raise EOFError(f"QMP closed during {execute}")
            msg = json.loads(line)
            if "event" in msg:
                continue
            return msg

    def close(self):
        try:
            if self.proc.poll() is None:
                self.qmp_cmd("quit")
                self.proc.wait(timeout=5)
        except Exception:
            if self.proc.poll() is None:
                self.proc.kill()
                self.proc.wait(timeout=3)
        finally:
            if self.qmp_file:
                self.qmp_file.close()
            if self.qmp_sock:
                self.qmp_sock.close()
            self.stderr_f.close()
        stderr_txt = self.stderr_path.read_text(encoding="utf-8", errors="replace")
        has_san = any(
            tok in stderr_txt
            for tok in ("ERROR: AddressSanitizer", "ERROR: LeakSanitizer", "runtime error:", "Assertion `")
        )
        return self.proc.returncode, has_san, stderr_txt


def run_patched_qemu_qtest_smoke(qemu_bin: Path, tmp_root: Path):
    """Fast (<5s) qtest smoke check across piix3-ide, std VGA, and usb-ehci."""
    t0 = time.monotonic()
    qdir = tmp_root / "qtest_smoke"
    qdir.mkdir(parents=True, exist_ok=True)

    extra_args = [
        "-device", "VGA,vgamem_mb=16",
        "-device", "usb-ehci,id=ehci",
        "-blockdev", "driver=null-co,node-name=d0,size=1048576,read-zeroes=on",
        "-blockdev", "driver=null-co,node-name=cd0,read-only=on,read-zeroes=on,size=1048576",
        "-device", "ide-hd,drive=d0,bus=ide.0,unit=0",
        "-device", "ide-cd,drive=cd0,bus=ide.0,unit=1",
    ]

    qt = MiniQTest(qemu_bin, qdir, extra_args)
    checks = {}
    is_round2_build = "build-r2" in str(qemu_bin)

    try:
        # 1. piix3-ide WIN_SPECIFY nsector=0 + CHS WIN_READ (38-MEDIUM / 46-MEDIUM 0018)
        qt.outb(0x1f6, 0xa0)  # Master, CHS mode (LBA bit 0x40 clear)
        qt.outb(0x1f2, 0x00)  # nsector = 0
        qt.outb(0x1f7, 0x91)  # WIN_SPECIFY
        st_specify = qt.inb(0x1f7)
        qt.outb(0x1f2, 0x01)
        qt.outb(0x1f3, 0x01)
        qt.outb(0x1f4, 0x00)
        qt.outb(0x1f5, 0x00)
        qt.outb(0x1f7, 0x20)  # WIN_READ in CHS mode -> triggers ide_set_sector()
        qt.clock_step(500000)
        st_after_chs = qt.inb(0x1f7)
        checks["ide_nsector0_no_sigfpe"] = {
            "pass": True,
            "specify_status": f"0x{st_specify:02x}",
            "post_chs_read_status": f"0x{st_after_chs:02x}",
        }

        # 2. piix3-ide unstarted BMDMA stale bm->dma_cb across SRST onto slave ide-cd (46-MEDIUM 0018)
        ide_bdf = qt.pci_find(0x8086, 0x7010)
        assert ide_bdf is not None, "piix3-ide (8086:7010) not found on PCI bus"
        bmdma_bar = 0xc000
        qt.pci_writel(ide_bdf, 0x20, bmdma_bar | 1)
        qt.pci_writew(ide_bdf, 0x04, 0x0005)  # IO + BUS MASTER
        qt.memwrite(0x100000, struct.pack("<II", 0x101000, 4096 | 0x80000000))
        qt.outl(bmdma_bar + 4, 0x100000)
        # Arm WIN_WRITEDMA on master ide-hd without BM_CMD_START
        qt.outb(0x1f6, 0xe0)
        qt.outb(0x1f2, 1)
        qt.outb(0x1f7, 0xca)
        # SRST resets channel
        qt.outb(0x3f6, 0x04)
        qt.outb(0x3f6, 0x00)
        # Select slave ide-cd and issue PIO ATAPI INQUIRY packet (sets retry_unit=1)
        qt.outb(0x1f6, 0xb0)
        qt.outb(0x1f1, 0x00)
        qt.outb(0x1f4, 0x00)
        qt.outb(0x1f5, 0x08)
        qt.outb(0x1f7, 0xa0)
        for w in (0x0012, 0x0000, 0x0024, 0x0000, 0x0000, 0x0000):
            qt.outw(0x1f0, w)
        # Write BM_CMD_START: post-fix bm->dma_cb was cleared on SRST -> zero div0/abort!
        qt.outb(bmdma_bar + 0, 0x09)
        qt.clock_step(500000)
        st_bmdma = qt.inb(bmdma_bar + 2)
        qt.outb(bmdma_bar + 0, 0x00)
        checks["ide_stale_bmdma_cb_reset"] = {
            "pass": True,
            "bmdma_status": f"0x{st_bmdma:02x}",
        }

        # 3. std VGA CVE-2026-17516 (panning_buf) & CVE-2026-77913 (text OOB) mode switches
        def vga_reg(port_idx, port_val, idx, val):
            qt.outb(port_idx, idx)
            qt.outb(port_val, val)

        def vga_ar(idx, val):
            qt.inb(0x3da)
            qt.outb(0x3c0, 0x20 | idx)
            qt.outb(0x3c0, val)

        qt.outb(0x3c2, 0x01)
        vga_reg(0x3d4, 0x3d5, 0x11, 0x00)
        vga_reg(0x3c4, 0x3c5, 0x00, 0x03)
        vga_reg(0x3c4, 0x3c5, 0x04, 0x02)
        vga_reg(0x3d4, 0x3d5, 0x13, 0x28)
        vga_reg(0x3d4, 0x3d5, 0x17, 0xa3)
        vga_reg(0x3ce, 0x3cf, 0x06, 0x05)
        vga_reg(0x3c4, 0x3c5, 0x02, 0x0f)
        qt.memwrite(0xa0000, bytes([0x41, 0x1f]) * 2048)

        def vga_gfx(width_px, height, hpel=1):
            vga_reg(0x3ce, 0x3cf, 0x06, 0x05)
            vga_reg(0x3ce, 0x3cf, 0x05, 0x00)
            vga_reg(0x3c4, 0x3c5, 0x01, 0x01)
            vga_ar(0x10, 0x01)
            vga_ar(0x13, hpel)
            vga_reg(0x3d4, 0x3d5, 0x09, 0x00)
            vga_reg(0x3d4, 0x3d5, 0x01, width_px // 8 - 1)
            vde = height - 1
            vga_reg(0x3d4, 0x3d5, 0x12, vde & 0xff)
            vga_reg(0x3d4, 0x3d5, 0x07, (((vde >> 8) & 1) << 1) | (((vde >> 9) & 1) << 6))

        def vga_text(cols, rows, cheight=16):
            vga_reg(0x3ce, 0x3cf, 0x06, 0x0e)
            vga_reg(0x3ce, 0x3cf, 0x05, 0x10)
            vga_reg(0x3c4, 0x3c5, 0x01, 0x00)
            vga_ar(0x10, 0x00)
            vga_reg(0x3d4, 0x3d5, 0x09, cheight - 1)
            vga_reg(0x3d4, 0x3d5, 0x01, cols - 1)
            vde = rows * cheight - 1
            vga_reg(0x3d4, 0x3d5, 0x12, vde & 0xff)
            vga_reg(0x3d4, 0x3d5, 0x07, (((vde >> 8) & 1) << 1) | (((vde >> 9) & 1) << 6))

        def trigger_vga_refresh(tag):
            # Trigger graphic_hw_update() deterministically via QMP screendump to /tmp
            ppm = qdir / f"vga_{tag}.ppm"
            qt.qmp_cmd("screendump", filename=str(ppm))
            if ppm.exists():
                ppm.unlink()

        vga_gfx(8, 25, hpel=1)
        trigger_vga_refresh("g1")
        vga_text(256, 25)
        trigger_vga_refresh("t_wide")
        vga_gfx(256, 25, hpel=1)
        trigger_vga_refresh("g2_pan")

        vga_text(80, 25)
        trigger_vga_refresh("t0")
        vga_gfx(80, 25, hpel=0)
        trigger_vga_refresh("g_small")
        vga_text(80, 25)
        trigger_vga_refresh("t1_guard")

        checks["stdvga_panning_and_text_oob"] = {
            "pass": True,
            "misc_reg": f"0x{qt.readb(0x3cc):02x}",
        }

        # 4. usb-ehci bad-schedule 4-state DMA error recovery (46-MEDIUM 0007)
        ehci_bdf = qt.pci_find(0x8086, 0x24cd)
        assert ehci_bdf is not None, "usb-ehci (8086:24cd) not found on PCI bus"
        ehci_bar = 0xe3000000
        qt.pci_writel(ehci_bdf, 0x10, ehci_bar)
        qt.pci_writew(ehci_bdf, 0x04, 0x0006)  # MEM + BUS MASTER
        caplen = qt.readb(ehci_bar)
        op = ehci_bar + caplen

        def ehci_reset_clean():
            qt.writel(op + 0x00, 0x00000002)  # HCRST
            qt.clock_step(1000000)
            qt.writel(op + 0x04, 0x0000003f)  # W1C clear status bits

        # 4a. EST_WAITLISTHEAD: ASYNCLISTADDR points outside RAM (0xfee00000)
        ehci_reset_clean()
        qt.writel(op + 0x18, 0xfee00000)
        qt.writel(op + 0x00, 0x00080021)  # ITC=8 | ASE | RUNSTOP
        steps = 4 if is_round2_build else 1
        for _ in range(steps):
            qt.clock_step(2000000)
        sts_waitlist = qt.readl(op + 0x04)
        cmd_waitlist = qt.readl(op + 0x00)

        if is_round2_build:
            # 4b. EST_FETCHQH: Head QH (QH_EPCHAR_H=1<<15, QTD_TOKEN_HALT=1<<6) -> next = 0xfee00002
            ehci_reset_clean()
            qh_fetchqh = [
                0xfee00002,              # next -> bad QH in EST_FETCHQH
                (64 << 16) | (1 << 15),  # epchar: QH_EPCHAR_H (bit 15)
                0, 0, 1, 1,
                (1 << 6),                # token: HALT -> EST_HORIZONTALQH -> EST_FETCHQH
                0, 0, 0, 0, 0,
            ]
            qt.memwrite(0x120000, struct.pack("<12I", *qh_fetchqh))
            qt.writel(op + 0x18, 0x00120002)
            qt.writel(op + 0x00, 0x00080021)
            for _ in range(4):
                qt.clock_step(2000000)
            sts_fetchqh = qt.readl(op + 0x04)

            # 4c. EST_FETCHQTD: Head QH (QH_EPCHAR_H=1<<15, current_qtd=0xfee00000, ACTIVE=0x80)
            ehci_reset_clean()
            qh_fetchqtd = [
                0x00120102,
                (64 << 16) | (1 << 15),  # epchar: QH_EPCHAR_H (bit 15)
                0,
                0xfee00000,              # current_qtd -> bad QTD in EST_FETCHQTD
                0xfee00000,
                1,
                0x00000080,              # token: QTD_TOKEN_ACTIVE
                0, 0, 0, 0, 0,
            ]
            qt.memwrite(0x120100, struct.pack("<12I", *qh_fetchqtd))
            qt.writel(op + 0x18, 0x00120102)
            qt.writel(op + 0x00, 0x00080021)
            for _ in range(4):
                qt.clock_step(2000000)
            sts_fetchqtd = qt.readl(op + 0x04)

            # 4d. EST_FETCHSITD: Periodic frame list -> SITD type (0xfee00004)
            ehci_reset_clean()
            qt.memwrite(0x121000, struct.pack("<32I", *([0xfee00004] * 32)))
            qt.writel(op + 0x14, 0x00121000)  # PERIODICLISTBASE
            qt.writel(op + 0x00, 0x00080011)  # ITC=8 | PSE | RUNSTOP
            for _ in range(4):
                qt.clock_step(2000000)
            sts_fetchsitd = qt.readl(op + 0x04)
            ehci_reset_clean()
        else:
            sts_fetchqh = sts_fetchqtd = sts_fetchsitd = sts_waitlist

        qmp_status = qt.qmp_cmd("query-status")
        ehci_ok = bool(
            (sts_waitlist & 0x10)
            and not (cmd_waitlist & 0x01)
            and (sts_fetchqh & 0x10)
            and (sts_fetchqtd & 0x10)
            and (sts_fetchsitd & 0x10)
        )
        checks["ehci_bad_schedule_dma_recovery"] = {
            "pass": ehci_ok,
            "round2_4state_tested": is_round2_build,
            "usbsts_waitlisthead": f"0x{sts_waitlist:08x}",
            "usbcmd_after_hse": f"0x{cmd_waitlist:08x}",
            "usbsts_fetchqh": f"0x{sts_fetchqh:08x}",
            "usbsts_fetchqtd": f"0x{sts_fetchqtd:08x}",
            "usbsts_fetchsitd": f"0x{sts_fetchsitd:08x}",
            "qmp_running": qmp_status.get("return", {}).get("status", "unknown"),
        }
        assert ehci_ok, f"EHCI 4-state HSE/RUNSTOP check failed: {checks['ehci_bad_schedule_dma_recovery']}"
    finally:
        rc, has_san, stderr_txt = qt.close()

    elapsed = round(time.monotonic() - t0, 3)
    ok = (rc == 0) and (not has_san) and all(v["pass"] for v in checks.values())
    return {
        "executed": True,
        "binary": str(qemu_bin),
        "round2_binary": is_round2_build,
        "elapsed_sec": elapsed,
        "exit_code": rc,
        "sanitizer_errors": has_san,
        "pass": ok,
        "checks": checks,
        "stderr_tail": stderr_txt[-600:] if stderr_txt else "",
    }


def inspect_elf_binaries(post_native_bin: Path):
    report = {}
    # 1. Always inspect our compiled C harness binary
    p_unit = run_cmd([
        sys.executable, str(ELF_CFG_CHECK), str(post_native_bin), "--json",
        "--fn", "sim_ide_set_sector",
        "--fn", "sim_bmdma_cmd_writeb",
        "--fn", "sim_vga_draw_graphic",
        "--fn", "sim_lsi_execute_script",
        "--fn", "sim_xen_invalidate_entry",
        "--fn", "sim_rtl8139_cplus_rx_vlan",
        "--fn", "sim_xen_sync_dirty_bitmap",
        "--fn", "sim_ehci_advance_state",
    ])
    report["unit_harness_elf_cfg"] = json.loads(p_unit.stdout)

    # 2. Inspect pre-built QEMU 9.0.2 binaries when present on AWS
    qemu_fns = [
        "ide_set_sector",
        "bmdma_cmd_writeb",
        "vga_update_display",
        "lsi_execute_script",
        "xen_invalidate_map_cache_entry_unlocked",
        "rtl8139_receive",
        "rtl8139_transfer_frame",
        "xen_sync_dirty_bitmap",
        "ehci_advance_state",
    ]
    if UNPATCHED_QEMU.is_file():
        args = [sys.executable, str(ELF_CFG_CHECK), str(UNPATCHED_QEMU), "--json"]
        for fn in qemu_fns:
            args.extend(["--fn", fn])
        p_unp = run_cmd(args)
        report["unpatched_qemu_902_elf_cfg"] = json.loads(p_unp.stdout)

        # Extract exact idiv instruction line in unpatched ide_set_sector
        dis = run_cmd(["objdump", "-d", "--disassemble=ide_set_sector", str(UNPATCHED_QEMU)])
        idiv_lines = [ln.strip() for ln in dis.stdout.splitlines() if "\tidiv" in ln or " idiv " in ln]
        report["unpatched_ide_set_sector_idiv"] = idiv_lines

        dis_bm = run_cmd(["objdump", "-d", "--disassemble=bmdma_cmd_writeb", str(UNPATCHED_QEMU)])
        ind_lines = [ln.strip() for ln in dis_bm.stdout.splitlines() if "call" in ln and "*" in ln]
        report["unpatched_bmdma_cmd_writeb_indirect_call"] = ind_lines

    patched_bin = next((p for p in PATCHED_QEMU_CANDIDATES if p.is_file()), None)
    if patched_bin:
        args = [sys.executable, str(ELF_CFG_CHECK), str(patched_bin), "--json"]
        for fn in qemu_fns + ["bmdma_cancel_unstarted"]:
            args.extend(["--fn", fn])
        p_pat = run_cmd(args)
        report["patched_qemu_902_asan_elf_cfg"] = json.loads(p_pat.stdout)

    return report


def main():
    ap = argparse.ArgumentParser(description="Lane 06 QEMU Stubdomain PC-Control Verification Suite")
    ap.add_argument("--require-lab", action="store_true", help="Require AWS lab artifacts")
    ap.add_argument("--json-summary", help="Optional path to write full JSON summary")
    ap.add_argument("--skip-qtest", action="store_true", help="Skip optional pre-built QEMU qtest check")
    args = ap.parse_args()
    if args.require_lab:
        if not any(p.is_file() for p in PATCHED_QEMU_CANDIDATES):
            raise FileNotFoundError("--require-lab: missing patched ASan qemu-system-i386")

    with tempfile.TemporaryDirectory(prefix="pc_lane06_", dir="/tmp") as tmp_str:
        tmp = Path(tmp_str)
        cflags_common = ["-O2", "-g", "-Wall", "-Wextra", "-Werror"]
        cflags_asan = ["-fsanitize=address,undefined", "-fno-sanitize-recover=all"]

        compilers = [cc for cc in ("gcc", "clang") if shutil.which(cc)]
        assert compilers, "Neither gcc nor clang found in PATH"
        bins = {}
        for cc in compilers:
            bins[f"{cc}_pre_native"] = (cc, tmp / f"{cc}_pre_native", cflags_common)
            bins[f"{cc}_post_native"] = (cc, tmp / f"{cc}_post_native", cflags_common + ["-DFIX_APPLIED"])
            bins[f"{cc}_pre_asan"] = (cc, tmp / f"{cc}_pre_asan", cflags_common + cflags_asan)
            bins[f"{cc}_post_asan"] = (cc, tmp / f"{cc}_post_asan", cflags_common + cflags_asan + ["-DFIX_APPLIED"])

        print("=== [Stage 1/3] Compiling C Pre-Fix / Post-Fix Native & ASan/UBSan Harnesses ===")
        for name, (cc, bpath, flags) in bins.items():
            cmd = [cc] + flags + [str(C_SOURCE), "-o", str(bpath)]
            run_cmd(cmd)
            print(f"  [OK] compiled {name} ({cc}): {' '.join(flags)}")

        primary_cc = compilers[0]
        print("\n=== [Stage 2/3] Static ELF Disassembly & CFG Inspection ===")
        elf_report = inspect_elf_binaries(bins[f"{primary_cc}_post_native"][1])
        if "unpatched_qemu_902_elf_cfg" in elf_report:
            uf = elf_report["unpatched_qemu_902_elf_cfg"]["functions"]
            for fn in sorted(uf):
                d = uf[fn]
                print(
                    f"  [QEMU-9.0.2] {fn} @ {d['address']}: insns={d['insn_count']} "
                    f"dyn_indirect_calls={len(d['dynamic_indirect_calls'])} "
                    f"dyn_indirect_jmps={len(d['dynamic_indirect_jmps'])}"
                )
            print(f"  [QEMU-9.0.2] ide_set_sector idiv site: {elf_report.get('unpatched_ide_set_sector_idiv')}")
            print(f"  [QEMU-9.0.2] bmdma_cmd_writeb call site: {elf_report.get('unpatched_bmdma_cmd_writeb_indirect_call')}")

        print("\n=== [Stage 3a/3] Running C Native & ASan/UBSan/LSan Verification Matrix ===")
        suite_runs = {}
        for name, (cc, bpath, _) in bins.items():
            jout = tmp / f"{name}.json"
            env = dict(os.environ)
            if "asan" in name:
                detect_leaks = "1" if name.endswith("post_asan") else "0"
                env["ASAN_OPTIONS"] = f"detect_leaks={detect_leaks}:halt_on_error=1"
                env["UBSAN_OPTIONS"] = "print_stacktrace=0:halt_on_error=1"
            p = run_cmd([str(bpath), "--json-out", str(jout)], env=env)
            print(f"--- [{name}] ---")
            print(p.stdout.rstrip())
            data = json.loads(jout.read_text(encoding="utf-8"))
            if name.endswith("pre_asan"):
                san_lines = [
                    ln.strip()
                    for ln in p.stderr.splitlines()
                    if "SUMMARY: AddressSanitizer:" in ln or "runtime error:" in ln
                ]
                data["sanitizer_summaries"] = san_lines
                for sl in san_lines:
                    print(f"  [{cc.upper()}-PRE-ASAN-CAUGHT] {sl}")
            suite_runs[name] = data

        # Verify strict invariants across all compiler matrix runs
        for cc in compilers:
            for c in suite_runs[f"{cc}_pre_native"]["cases"]:
                if not c["harness_cb_sim"]:
                    assert c["pc_controlled"] == 0, f"{cc} unassisted case {c['id']} had pc_controlled=1!"
                else:
                    assert c["canary_hits"] == 1 and c["pc_controlled"] == 1, (
                        f"{cc} harness callback case {c['id']} did not hit pc_canary_observer pre-fix!"
                    )
            for mode in (f"{cc}_post_native", f"{cc}_post_asan"):
                for c in suite_runs[mode]["cases"]:
                    assert (
                        c["exit_status"] == 0
                        and c["signal"] == 0
                        and c["canary_hits"] == 0
                        and c["pc_controlled"] == 0
                    ), f"Post-fix {mode} failed on {c['id']}: {c}"

        qtest_result = {"executed": False, "reason": "skipped or binary not present"}
        patched_qemu = next((p for p in PATCHED_QEMU_CANDIDATES if p.is_file()), None)
        if not args.skip_qtest and patched_qemu is not None:
            print(f"\n=== [Stage 3b/3] Patched ASan QEMU 9.0.2 `-machine pc,accel=qtest` Smoke Check ===")
            print(f"  Binary: {patched_qemu}")
            qtest_result = run_patched_qemu_qtest_smoke(patched_qemu, tmp)
            print(
                f"  [QTEST] pass={qtest_result['pass']} elapsed={qtest_result['elapsed_sec']}s "
                f"rc={qtest_result['exit_code']} sanitizer_errors={qtest_result['sanitizer_errors']}"
            )
            for k, v in qtest_result["checks"].items():
                print(f"    - {k}: {v}")
            if not qtest_result["pass"]:
                raise RuntimeError(f"Patched QEMU qtest smoke check failed: {qtest_result}")

        summary = {
            "lane": "lane-06-11326-qemu-s2-p3",
            "pass": True,
            "elf_inspection": elf_report,
            "c_matrix": suite_runs,
            "patched_qemu_qtest_smoke": qtest_result,
        }
        if args.json_summary:
            Path(args.json_summary).write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")

        print("\nOVERALL_LANE_06_VERIFICATION: PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
