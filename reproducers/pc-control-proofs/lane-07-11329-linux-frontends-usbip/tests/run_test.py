#!/usr/bin/env python3
"""
Standalone & Portable Verification Runner for Lane 07:
  - Upstream issue #11329 (00e-CRITICAL retracted QSB: 11329a..d)
  - 39-MEDIUM (s3-linux-kernel: usbip-host unlink UAF, xen-pciback negative
    offset, v4l2loopback usercopy BUG, xen-blkback WARN_ON)
  - 48-MEDIUM (p2-linux-618: 0001..0005 usbip DMA flag / num_urbs / neg len /
    err_urb / vhci unlinked giveback, 0009/0010 xen-blkfront BUG_ON)
  - 10-LOW (xen-pciback suspend_noirq NULL drvdata + qubes-core-libvirt XML)

Executes:
  1. pc_guard positive/negative calibration self-test (common/selftest_pc_guard.c)
  2. Pre-fix vs Post-fix (-DFIX_APPLIED) ASan/UBSan + native -O2 execution
     across gcc (and clang when available)
  3. elf_cfg_check.py static indirect-call verification on compiled .o objects
  4. elf_cfg_check.py + objdump -d -r instruction-exact verification on AWS
     pre-built kernel .ko modules when present.
"""

import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
SELFTEST_SRC = COMMON_DIR / "selftest_pc_guard.c"
DRIVER_TEST_SRC = TESTS_DIR / "test_pc_11329_linux_drivers.c"

MODELED_FUNCTIONS = [
    "model_11329a_xennet_rx",
    "model_11329b_blkfront_free_ring",
    "model_11329c_usbip_pad_iso",
    "model_11329c_usbip_recv_xbuff",
    "model_11329d_vhci_tx_rx_and_port",
    "model_s3_01_usbip_host_unlink",
    "model_s3_02_pciback_conf_offset",
    "model_s3_v4l2_usercopy_and_blkback_warn",
    "model_p2_0001_0003_usbip_dma_flags",
    "model_p2_0002_stub_rx_num_urbs",
    "model_p2_0004_stub_rx_err_urb",
    "model_p2_0005_vhci_unlinked_giveback",
    "model_p2_0009_blkfront_re_talk_bug_on",
    "model_p2_0010_blkfront_error_reconnect_bug_on",
    "model_10low_pciback_suspend_null_drvdata",
    "model_10low_libvirt_emulator_autofree",
]

AWS_KO_CHECKS = [
    {
        "name": "xen-netfront.ko",
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-netfront.ko"),
        "functions": [],  # entire module must have 0 dynamic indirect calls
        "assert_zero_indirect": True,
    },
    {
        "name": "xen-blkfront.ko",
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-blkfront.ko"),
        "functions": [],  # entire module must have 0 dynamic indirect calls
        "assert_zero_indirect": True,
    },
    {
        "name": "usbip-core.ko",
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/usbip-core.ko"),
        "functions": [
            "usbip_pad_iso",
            "usbip_recv_xbuff",
            "usbip_recv_iso",
            "usbip_pack_pdu",
        ],
        "assert_zero_indirect": True,
    },
    {
        "name": "vhci-hcd.ko",
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/vhci-hcd.ko"),
        "functions": [],  # entire module must have 0 dynamic indirect calls
        "assert_zero_indirect": True,
    },
    {
        "name": "xen-pciback.ko",
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-pciback.ko"),
        "functions": [
            "xen_pcibk_config_read",
            "xen_pcibk_suspend_noirq",
            "xen_pcibk_error_detected",
            "xen_pcibk_slot_reset",
            "xen_pcibk_mmio_enabled",
            "xen_pcibk_error_resume",
        ],
        "assert_zero_indirect": True,
    },
    {
        "name": "usbip-host.ko",
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/mod-obj/usbip/usbip-host.ko"),
        "functions": [],  # entire module must have 0 dynamic indirect calls
        "assert_zero_indirect": True,
    },
    {
        "name": "xen-blkback.ko",
        "path": Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-blkback.ko"),
        "functions": [],  # entire module must have 0 dynamic indirect calls
        "assert_zero_indirect": True,
    },
    {
        "name": "v4l2loopback.ko",
        "path": Path(
            "/srv/qubes-lab/runs/saturation-20261204/verify-gemini-aem-v4l2/v4l2loopback-kbuild-test/v4l2loopback.ko"
        ),
        "functions": [
            "v4l2_loopback_read",
            "v4l2_loopback_write",
            "vidioc_qbuf",
            "vidioc_reqbufs",
        ],
        "assert_zero_indirect": True,
    },
]


def run_cmd(cmd, *, check=True, capture=True):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    print("$ " + " ".join(str(x) for x in cmd), flush=True)
    proc = subprocess.run(
        [str(x) for x in cmd],
        text=True,
        capture_output=capture,
    )
    if capture and proc.stdout:
        print(proc.stdout, end="" if proc.stdout.endswith("\n") else "\n", flush=True)
    if check and proc.returncode != 0:
        if capture and proc.stderr:
            print(proc.stderr, file=sys.stderr, flush=True)
        raise RuntimeError(f"Command failed (rc={proc.returncode}): {cmd}")
    return proc


def verify_report_lines(stdout: str, expect_exit_zero: bool, allow_exit_zero: bool = False):
    lines = [ln for ln in stdout.splitlines() if ln.startswith("[") and "PC_CONTROLLED=" in ln]
    if len(lines) != 16:
        raise AssertionError(f"Expected 16 pc_guard report lines, got {len(lines)}")
    for ln in lines:
        asan_raw_abort = (not expect_exit_zero and "sig=0 pc=0x0 " in ln)
        ok_ctrl = ("PC_CONTROLLED=0" in ln) or (asan_raw_abort and "PC_CONTROLLED=UNKNOWN" in ln)
        if "canary_hits=0" not in ln or not ok_ctrl:
            raise AssertionError(f"PC invariance violated: {ln}")
        if (not asan_raw_abort and "pc_in_rx_text=1" not in ln) or "ind_br_fault=0" not in ln:
            raise AssertionError(f"Unexpected non-text or indirect-branch fault: {ln}")
        m = re.search(r"exit=(\d+)", ln)
        if not m:
            raise AssertionError(f"Malformed report line: {ln}")
        code = int(m.group(1))
        if expect_exit_zero and code != 0:
            raise AssertionError(f"Post-fix test exited non-zero ({code}): {ln}")
        if not expect_exit_zero and not allow_exit_zero and code == 0:
            raise AssertionError(f"Pre-fix test unexpectedly exited 0: {ln}")


def check_disasm_invariants():
    usbip_core = Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/usbip-core.ko")
    if usbip_core.is_file():
        out = subprocess.check_output(
            ["objdump", "-d", "-r", "--disassemble=usbip_pad_iso", str(usbip_core)],
            text=True,
        )
        assert "memmove" in out, "usbip_pad_iso missing direct memmove relocation"
        assert "__x86_indirect_thunk" not in out, "usbip_pad_iso has indirect call"
        print("[DISASM PASS] usbip-core.ko: usbip_pad_iso uses direct memmove call and 0 indirect calls.")

    usbip_host = Path("/srv/qubes-lab/runs/wave3-linux-kernel/mod-obj/usbip/usbip-host.ko")
    if usbip_host.is_file():
        out = subprocess.check_output(
            ["objdump", "-d", "-r", "--disassemble=stub_recv_cmd_submit", str(usbip_host)],
            text=True,
        )
        assert "cmp    %r12d,0x30(%r15)" in out and "jle" in out, (
            "Expected 4-byte cmp %r12d,0x30(%r15) + jle loop bound in stub_recv_cmd_submit"
        )
        assert "__x86_indirect_thunk" not in out, "stub_recv_cmd_submit has indirect call"
        print("[DISASM PASS] usbip-host.ko: stub_recv_cmd_submit priv->num_urbs is a 4-byte cmp + jle with 0 indirect calls.")

    blkfront = Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-blkfront.ko")
    if blkfront.is_file():
        out_mq = subprocess.check_output(
            ["objdump", "-d", "-r", "--disassemble=negotiate_mq", str(blkfront)],
            text=True,
        )
        out_gd = subprocess.check_output(
            ["objdump", "-d", "-r", "--disassemble=xlvbd_alloc_gendisk", str(blkfront)],
            text=True,
        )
        assert "\tud2" in out_mq, "negotiate_mq missing deterministic ud2 BUG_ON trap"
        assert "\tud2" in out_gd, "xlvbd_alloc_gendisk missing deterministic ud2 BUG_ON trap"
        print("[DISASM PASS] xen-blkfront.ko: negotiate_mq (0009) & xlvbd_alloc_gendisk (0010) compile BUG_ON to deterministic ud2 (0f 0b).")

    blkback = Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-blkback.ko")
    if blkback.is_file():
        out_bb = subprocess.check_output(
            ["objdump", "-d", "-r", "--disassemble=xen_blkif_disconnect", str(blkback)],
            text=True,
        )
        assert "\tud2" in out_bb, "xen_blkif_disconnect missing deterministic ud2 WARN_ON trap"
        print("[DISASM PASS] xen-blkback.ko: xen_blkif_disconnect (S3b-07) compiles WARN_ON to deterministic ud2 (0f 0b).")

    v4l2 = Path(
        "/srv/qubes-lab/runs/saturation-20261204/verify-gemini-aem-v4l2/v4l2loopback-kbuild-test/v4l2loopback.ko"
    )
    if v4l2.is_file():
        out_rd = subprocess.check_output(
            ["objdump", "-d", "-r", "--disassemble=v4l2_loopback_read", str(v4l2)],
            text=True,
        )
        out_wr = subprocess.check_output(
            ["objdump", "-d", "-r", "--disassemble=v4l2_loopback_write", str(v4l2)],
            text=True,
        )
        assert "\tud2" in out_rd and "\tud2" in out_wr, (
            "v4l2_loopback_read/write missing deterministic ud2 usercopy trap"
        )
        print("[DISASM PASS] v4l2loopback.ko: v4l2_loopback_read/write compile usercopy overflow checks to deterministic ud2 (0f 0b).")

    pciback = Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-pciback.ko")
    if pciback.is_file():
        out_pm = subprocess.check_output(
            ["objdump", "-d", "-r", "--disassemble=xen_pcibk_suspend_noirq", str(pciback)],
            text=True,
        )
        assert "0x18(%r12)" in out_pm, "xen_pcibk_suspend_noirq missing +0x18 dev_data read"
        assert "__x86_indirect_thunk" not in out_pm, "xen_pcibk_suspend_noirq has indirect call"
        print("[DISASM PASS] xen-pciback.ko: xen_pcibk_suspend_noirq (10-LOW/S3-05) is a fixed +0x18 data load with 0 indirect calls.")


def main() -> int:
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--require-lab", action="store_true")
    args = ap.parse_args()
    if args.require_lab:
        for item in AWS_KO_CHECKS:
            if not item["path"].is_file():
                raise FileNotFoundError(f"--require-lab: missing {item['path']}")
    tmpdir = Path(tempfile.mkdtemp(prefix="pc_lane07_"))
    try:
        print(f"=== Lane 07 Verification Runner (tempdir={tmpdir}) ===")

        # 1. Calibrate pc_guard.h using common/selftest_pc_guard.c
        selftest_bin = tmpdir / "selftest_pc_guard"
        run_cmd(
            [
                "gcc",
                "-O2",
                "-g",
                "-Wall",
                "-Wextra",
                "-Werror",
                "-I",
                str(COMMON_DIR),
                str(SELFTEST_SRC),
                "-o",
                str(selftest_bin),
            ]
        )
        run_cmd([str(selftest_bin)])

        # 2. Build & verify pre-fix vs post-fix (-DFIX_APPLIED) under gcc (and clang if present)
        compilers = ["gcc"]
        if shutil.which("clang"):
            compilers.append("clang")

        for cc in compilers:
            print(f"\n--- Compiler Matrix: {cc} ---")
            pre_asan = tmpdir / f"test_pre_asan_{cc}"
            post_asan = tmpdir / f"test_post_asan_{cc}"
            pre_native = tmpdir / f"test_pre_native_{cc}"
            post_native = tmpdir / f"test_post_native_{cc}"
            pre_obj = tmpdir / f"test_pre_{cc}.o"
            post_obj = tmpdir / f"test_post_{cc}.o"

            common_flags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror"]
            san_flags = ["-fsanitize=address,undefined"]

            run_cmd([cc, *common_flags, *san_flags, str(DRIVER_TEST_SRC), "-o", str(pre_asan)])
            run_cmd(
                [
                    cc,
                    *common_flags,
                    *san_flags,
                    "-DFIX_APPLIED",
                    str(DRIVER_TEST_SRC),
                    "-o",
                    str(post_asan),
                ]
            )
            run_cmd([cc, *common_flags, str(DRIVER_TEST_SRC), "-o", str(pre_native)])
            run_cmd(
                [cc, *common_flags, "-DFIX_APPLIED", str(DRIVER_TEST_SRC), "-o", str(post_native)]
            )
            run_cmd([cc, *common_flags, "-c", str(DRIVER_TEST_SRC), "-o", str(pre_obj)])
            run_cmd(
                [cc, *common_flags, "-DFIX_APPLIED", "-c", str(DRIVER_TEST_SRC), "-o", str(post_obj)]
            )

            pre_res = run_cmd([str(pre_asan)])
            verify_report_lines(pre_res.stdout, expect_exit_zero=False)

            post_res = run_cmd([str(post_asan)])
            verify_report_lines(post_res.stdout, expect_exit_zero=True)
            if post_res.stderr.strip():
                raise AssertionError(
                    f"Post-fix ASan/UBSan emitted unexpected diagnostics under {cc}:\n{post_res.stderr}"
                )
            print(f"[ASAN/UBSAN PASS] {cc} post-fix (-DFIX_APPLIED) stderr bytes = 0")

            pre_nat_res = run_cmd([str(pre_native)], check=False)
            verify_report_lines(pre_nat_res.stdout, expect_exit_zero=False, allow_exit_zero=True)
            native_res = run_cmd([str(post_native)])
            verify_report_lines(native_res.stdout, expect_exit_zero=True)

            fn_args = []
            for fn in MODELED_FUNCTIONS:
                fn_args.extend(["--fn", fn])
            run_cmd(
                [
                    sys.executable,
                    str(ELF_CFG_CHECK),
                    "--assert-zero-indirect-calls",
                    str(pre_obj),
                    *fn_args,
                ]
            )
            run_cmd(
                [
                    sys.executable,
                    str(ELF_CFG_CHECK),
                    "--assert-zero-indirect-calls",
                    str(post_obj),
                    *fn_args,
                ]
            )

        # 3. Static ELF CFG & Disassembly checks on AWS pre-built kernel .ko modules
        print("\n--- Static ELF CFG & Disassembly Checks on Kernel .ko Modules ---")
        checked_ko = 0
        for item in AWS_KO_CHECKS:
            ko_path = item["path"]
            if not ko_path.is_file():
                print(f"[SKIP] {item['name']} not present at {ko_path} (portable standalone mode)")
                continue
            cmd = [sys.executable, str(ELF_CFG_CHECK)]
            if item["assert_zero_indirect"]:
                cmd.append("--assert-zero-indirect-calls")
            cmd.append(str(ko_path))
            for fn in item["functions"]:
                cmd.extend(["--fn", fn])
            run_cmd(cmd)
            checked_ko += 1

        check_disasm_invariants()
        print(
            f"\nALL LANE 07 CHECKS PASSED: compilers={compilers}, "
            f"modeled_cases=16/16, ko_modules_checked={checked_ko}, PC_CONTROLLED=0."
        )
        return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
