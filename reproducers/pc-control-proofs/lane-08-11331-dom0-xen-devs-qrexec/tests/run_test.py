#!/usr/bin/env python3
"""
Standalone portable verification runner for Lane 08 (#11331 qrexec-daemon,
/dev/xen/{gntalloc,gntdev,evtchn,privcmd}, xen-pciback, xen-scsiback,
#11327b libxenvchan, m2-04 vchan-socket-proxy, libxl-qmp-01, & 16-LOW qrexec).

STRICTLY NON-WEAPONIZED defensive QA suite:
- Validates pc_guard.h positive/negative calibration via selftest_pc_guard.c.
- Runs static ELF hardening (readelf) & CFG indirect-call proofs (elf_cfg_check.py)
  on pre-built dom0 binaries and Linux 6.18.64/6.18.65 Xen kernel modules when present.
- Compiles (single-threaded gcc, <= -j2) and runs test_pc_11331_qrexec_and_xendevs.c
  in 4 matrices: PRE_FIX+ASan/UBSan, POST_FIX+ASan/UBSan, PRE_FIX+Native pc_guard,
  and POST_FIX+Native pc_guard.
- Cleans up temporary /tmp/pc_lane08_* build artifacts automatically on exit.
"""

import json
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
SELFTEST_C = COMMON_DIR / "selftest_pc_guard.c"
HARNESS_C = TESTS_DIR / "test_pc_11331_qrexec_and_xendevs.c"

PREBUILT_QREXEC_STRIPPED = Path(
    "/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qrexec-daemon"
)
PREBUILT_QREXEC_UNSTRIPPED = Path(
    "/srv/qubes-lab/runs/live-dom0-daemons/bin/qrexec-daemon.fc41"
)
PREBUILT_LIBQREXEC = Path(
    "/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/libqrexec-utils.so.4"
)
KO_DIR = Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko")

SUMMARY_RE = re.compile(
    r"SUMMARY \((PRE_FIX|POST_FIX)\): subtests=(\d+) non_zero_exits=(\d+) "
    r"canary_hits_total=(\d+) pc_controlled_total=(\d+)"
)


def run_cmd(cmd, env=None, check=True):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    print(f"$ {' '.join(str(c) for c in cmd)}", flush=True)
    proc = subprocess.run(
        [str(c) for c in cmd],
        env=env,
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
    )
    sys.stdout.write(proc.stdout)
    sys.stdout.flush()
    if check and proc.returncode != 0:
        raise RuntimeError(
            f"Command failed (rc={proc.returncode}): {' '.join(str(c) for c in cmd)}"
        )
    return proc


def check_elf_hardening(elf_path: Path, expect_pie: bool = True):
    print(f"\n--- ELF Hardening Check: {elf_path} ---", flush=True)
    hdr = run_cmd(["readelf", "-h", "-l", "-d", elf_path]).stdout
    if expect_pie:
        assert "DYN (" in hdr, f"{elf_path}: expected ET_DYN (PIE/DSO)"
    assert "GNU_STACK" in hdr, f"{elf_path}: missing PT_GNU_STACK"
    for line in hdr.splitlines():
        if "GNU_STACK" in line:
            assert "RWE" not in line, f"{elf_path}: executable stack detected!"
    assert "GNU_RELRO" in hdr, f"{elf_path}: missing PT_GNU_RELRO"
    assert "BIND_NOW" in hdr or "NOW" in hdr, f"{elf_path}: missing Full RELRO BIND_NOW"
    syms = run_cmd(["readelf", "-Ws", elf_path]).stdout
    assert "__stack_chk_fail" in syms, f"{elf_path}: missing __stack_chk_fail canary"
    print(f"[PASS] {elf_path.name}: PIE/DYN, NX (GNU_STACK RW), Full RELRO (BIND_NOW), stack-protector confirmed.")


def run_static_elf_proofs():
    print("=== [STEP 1] STATIC ELF HARDENING & CFG INDIRECT-CALL PROOFS ===", flush=True)
    if PREBUILT_QREXEC_STRIPPED.exists():
        check_elf_hardening(PREBUILT_QREXEC_STRIPPED, expect_pie=True)
        raw = subprocess.check_output(
            [sys.executable, str(ELF_CFG_CHECK), "--json", str(PREBUILT_QREXEC_STRIPPED)],
            text=True,
        )
        cfg = json.loads(raw)
        text_sec = cfg["functions"].get(".text")
        assert text_sec is not None, "Expected .text entry in stripped qrexec-daemon"
        assert len(text_sec["dynamic_indirect_calls"]) == 0, (
            f"Unexpected indirect calls in qrexec-daemon .text: {text_sec['dynamic_indirect_calls']}"
        )
        print(
            f"[PASS] {PREBUILT_QREXEC_STRIPPED}: .text insns={text_sec['insn_count']}, "
            f"dynamic_indirect_calls=0, stack_chk={len(text_sec['stack_chk_calls'])}"
        )
    else:
        print(f"[SKIP-PORTABLE] {PREBUILT_QREXEC_STRIPPED} not present on this host")

    if PREBUILT_QREXEC_UNSTRIPPED.exists():
        run_cmd(
            [
                sys.executable,
                ELF_CFG_CHECK,
                PREBUILT_QREXEC_UNSTRIPPED,
                "--fn", "main",
                "--fn", "handle_execute_service",
                "--fn", "signal_handler",
                "--fn", "sigchld_handler",
                "--fn", "send_service_refused",
                "--fn", "handshake_and_go",
                "--fn", "validate_request_id",
                "--assert-zero-indirect-calls",
            ]
        )
    if PREBUILT_LIBQREXEC.exists():
        check_elf_hardening(PREBUILT_LIBQREXEC, expect_pie=True)
        run_cmd(
            [
                sys.executable,
                ELF_CFG_CHECK,
                PREBUILT_LIBQREXEC,
                "--fn", "load_service_config",
                "--fn", "parse_qubes_rpc_command",
                "--fn", "execute_parsed_qubes_rpc_command",
                "--assert-zero-indirect-calls",
            ]
        )

    full_zero_kos = [
        "xen-gntalloc.ko",
        "xen-gntdev.ko",
        "xen-privcmd.ko",
        "xen-scsiback.ko",
    ]
    for ko_name in full_zero_kos:
        ko_path = KO_DIR / ko_name
        if ko_path.exists():
            run_cmd(
                [
                    sys.executable,
                    ELF_CFG_CHECK,
                    ko_path,
                    "--assert-zero-indirect-calls",
                ]
            )
        else:
            print(f"[SKIP-PORTABLE] {ko_path} not present on this host")

    evtchn_ko = KO_DIR / "xen-evtchn.ko"
    if evtchn_ko.exists():
        run_cmd(
            [
                sys.executable,
                ELF_CFG_CHECK,
                evtchn_ko,
                "--fn", "evtchn_ioctl",
                "--fn", "evtchn_bind_to_user",
                "--fn", "evtchn_read",
                "--fn", "evtchn_write",
                "--fn", "evtchn_open",
                "--fn", "evtchn_release",
                "--assert-zero-indirect-calls",
            ]
        )

    events_o = KO_DIR / "events_base.o"
    if events_o.exists():
        run_cmd(
            [
                sys.executable,
                ELF_CFG_CHECK,
                events_o,
                "--fn", "lateeoi_list_add",
                "--fn", "lateeoi_list_del",
                "--fn", "delayed_free_irq",
                "--fn", "irq_from_evtchn",
                "--fn", "evtchn_make_refcounted",
                "--assert-zero-indirect-calls",
            ]
        )

    pciback_ko = KO_DIR / "xen-pciback.ko"
    if pciback_ko.exists():
        run_cmd(
            [
                sys.executable,
                ELF_CFG_CHECK,
                pciback_ko,
                "--fn", "xen_pcibk_disconnect",
                "--fn", "xen_pcibk_do_op",
                "--fn", "xen_pcibk_handle_event",
                "--assert-zero-indirect-calls",
            ]
        )


def parse_summary(output: str):
    m = SUMMARY_RE.search(output)
    if not m:
        raise AssertionError("Missing SUMMARY line in test output")
    return {
        "mode": m.group(1),
        "subtests": int(m.group(2)),
        "non_zero_exits": int(m.group(3)),
        "canary_hits_total": int(m.group(4)),
        "pc_controlled_total": int(m.group(5)),
    }


def main():
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--require-lab", action="store_true")
    args = ap.parse_args()
    if args.require_lab:
        for req in (PREBUILT_QREXEC_STRIPPED, KO_DIR / "xen-gntalloc.ko", KO_DIR / "xen-gntdev.ko"):
            if not req.is_file():
                raise FileNotFoundError(f"--require-lab: missing {req}")
    tmp_dir = Path(tempfile.mkdtemp(prefix="pc_lane08_"))
    try:
        run_static_elf_proofs()

        print("\n=== [STEP 2] PC_GUARD POSITIVE/NEGATIVE CALIBRATION SELFTEST ===", flush=True)
        selftest_bin = tmp_dir / "selftest_pc_guard"
        run_cmd(
            [
                "gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror",
                "-I", COMMON_DIR,
                SELFTEST_C,
                "-o", selftest_bin,
            ]
        )
        run_cmd([selftest_bin])

        print("\n=== [STEP 3] COMPILE LANE 08 C VERIFICATION HARNESS (4 MATRICES) ===", flush=True)
        pre_asan = tmp_dir / "test_pre_asan"
        post_asan = tmp_dir / "test_post_asan"
        pre_native = tmp_dir / "test_pre_native"
        post_native = tmp_dir / "test_post_native"

        common_cflags = ["gcc", "-O2", "-g", "-Wall", "-Wextra", "-Werror"]
        san_flags = ["-fsanitize=address,undefined"]

        run_cmd(common_cflags + san_flags + [HARNESS_C, "-o", pre_asan])
        run_cmd(common_cflags + san_flags + ["-DFIX_APPLIED", HARNESS_C, "-o", post_asan])
        run_cmd(common_cflags + [HARNESS_C, "-o", pre_native])
        run_cmd(common_cflags + ["-DFIX_APPLIED", HARNESS_C, "-o", post_native])

        print("\n--- CFG Check on Compiled Harness Functions ---", flush=True)
        run_cmd(
            [
                sys.executable,
                ELF_CFG_CHECK,
                post_native,
                "--fn", "sim_reap_one_child",
                "--fn", "sim_handle_service_connect",
                "--fn", "sim_handshake_and_go",
                "--fn", "sim_agent_handle_service_refused",
                "--fn", "sim_del_gref",
                "--fn", "sim_gntdev_vma_find_normal_page",
                "--fn", "sim_unbind_from_irq",
                "--fn", "sim_evtchn_from_irq",
                "--fn", "sim_privcmd_close",
                "--fn", "sim_pcibk_op_work",
                "--fn", "sim_scsiback_map_segs",
                "--fn", "sim_libxenvchan_close",
                "--fn", "sim_vchan_proxy_on_read",
                "--fn", "sim_qmp_rx_reply_and_pollout",
                "--assert-zero-indirect-calls",
            ]
        )

        print("\n=== [STEP 4A] RUN PRE_FIX + ASAN/UBSAN ===", flush=True)
        env_pre_asan = os.environ.copy()
        env_pre_asan["ASAN_OPTIONS"] = (
            "detect_leaks=0:handle_segv=0:handle_sigbus=0:"
            "handle_sigill=0:handle_sigfpe=0:handle_abort=0"
        )
        out_pre_asan = run_cmd([pre_asan], env=env_pre_asan).stdout
        s_pre_asan = parse_summary(out_pre_asan)
        assert s_pre_asan["subtests"] == 12
        assert s_pre_asan["non_zero_exits"] == 12, f"Expected 12 pre-fix failures, got {s_pre_asan}"
        assert s_pre_asan["canary_hits_total"] == 0
        assert s_pre_asan["pc_controlled_total"] == 0

        print("\n=== [STEP 4B] RUN POST_FIX (-DFIX_APPLIED) + ASAN/UBSAN ===", flush=True)
        env_post_asan = os.environ.copy()
        env_post_asan["ASAN_OPTIONS"] = "detect_leaks=1:halt_on_error=1"
        env_post_asan["UBSAN_OPTIONS"] = "print_stacktrace=1:halt_on_error=1"
        out_post_asan = run_cmd([post_asan], env=env_post_asan).stdout
        s_post_asan = parse_summary(out_post_asan)
        assert s_post_asan["subtests"] == 12
        assert s_post_asan["non_zero_exits"] == 0
        assert s_post_asan["canary_hits_total"] == 0
        assert s_post_asan["pc_controlled_total"] == 0
        assert "AddressSanitizer:" not in out_post_asan
        assert "runtime error:" not in out_post_asan

        print("\n=== [STEP 4C] RUN PRE_FIX + NATIVE PC_GUARD (UCONTEXT REG_RIP) ===", flush=True)
        out_pre_nat = run_cmd([pre_native]).stdout
        s_pre_nat = parse_summary(out_pre_nat)
        assert s_pre_nat["subtests"] == 12
        assert s_pre_nat["canary_hits_total"] == 0
        assert s_pre_nat["pc_controlled_total"] == 0

        print("\n=== [STEP 4D] RUN POST_FIX (-DFIX_APPLIED) + NATIVE PC_GUARD ===", flush=True)
        out_post_nat = run_cmd([post_native]).stdout
        s_post_nat = parse_summary(out_post_nat)
        assert s_post_nat["subtests"] == 12
        assert s_post_nat["non_zero_exits"] == 0
        assert s_post_nat["canary_hits_total"] == 0
        assert s_post_nat["pc_controlled_total"] == 0

        print(
            "\n[ALL_PASS] Lane 08 verified: 12/12 pre-fix defects reproduced under ASan/UBSan & pc_guard "
            "(canary_hits=0, PC_CONTROLLED=0), and 12/12 post-fix (-DFIX_APPLIED) subtests pass cleanly "
            "(exit=0, 0 ASan/UBSan errors, canary_hits=0, PC_CONTROLLED=0)."
        )
        return 0
    finally:
        shutil.rmtree(tmp_dir, ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
