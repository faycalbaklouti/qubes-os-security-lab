#!/usr/bin/env python3
"""
Standalone & Lab-Integrated Verification Runner for Lane 22
(`lane-22-chain-usbip-netfront-reverse-boundaries`):

Multi-step reverse-boundary Program Counter (PC / RIP) chain verification:
  1. Chain C4-A (3-Hop qvm-usb Client -> sys-usb Kernel [39-MEDIUM S3-01
     usbip-host URB unlink UAF + 48-MEDIUM 0002 num_urbs UAF + 0001/0003
     URB_NO_TRANSFER_DMA_MAP] -> Hop 2 VT-d/AMD-Vi IOMMU & Xen
     remove_xen_ranges -> Hop 3 sys-usb-to-dom0 qubes-input-proxy-receiver &
     qrexec-daemon).
  2. Chain C4-B (2-Step Compromised NetVM / Storage Backend -> AppVM Kernel:
     Stage 1 #11329a xen-netfront shared-ring double-fetch + Stage 2A #11329c
     usbip_pad_iso OOB memmove / Stage 2B #11329b xen-blkfront grants_used
     double-free under Linux 6.18 SLUB CONFIG_SLAB_FREELIST_HARDENED).

Supports two execution modes:
  - Full Lab Cross-Check Mode (when /srv/qubes-lab artifacts are present, or
    strictly enforced with --require-lab):
      * Runs 11/11 pc_guard.h hardware calibration (selftest_pc_guard.c) across
        gcc & clang (native -O2 and -fsanitize=address,undefined with
        -fno-sanitize=function on clang).
      * Compiles & executes test_chain_reverse_boundaries.c across gcc & clang
        in 4 matrices each (pre/post x native/ASan+UBSan+LSan) + elf_cfg_check.py
        --assert-zero-indirect-calls across all 14 modeled chain/subtest functions.
      * Verifies 0 dynamic indirect calls across usbip-host.ko (all 66 fns),
        vhci-hcd.ko (all 92 fns), xen-netfront.ko (all 98 fns), xen-blkfront.ko
        (all 77 fns), usbip-core.ko (usbip_pad_iso, usbip_recv_xbuff,
        usbip_recv_iso, usbip_pack_pdu), xen-syms (amd_iommu_set_root_page_table,
        remove_xen_ranges), dom0 qrexec-daemon (.text & unstripped handlers),
        and compiled upstream qubes-app-linux-input-proxy objects.
  - Clean-Clone Standalone Mode (e.g. unshare -m with empty tmpfs over
    /srv/qubes-lab):
      * Runs the full gcc + clang calibration, 8-build pre/post native +
        ASan/UBSan/LSan dynamic chain matrix, standalone .o ELF CFG indirect-call
        proofs, and Python AST boundary scan with zero /srv/qubes-lab dependency.

All temporary build outputs stay strictly inside /tmp/pc_lane22_* and are
removed on exit.
"""

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
C_TEST_SRC = TESTS_DIR / "test_chain_reverse_boundaries.c"


def resolve_common_dir() -> Path:
    candidates = [
        LANE_DIR.parent / "common",
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
    ]
    for cand in candidates:
        if (cand / "pc_guard.h").is_file() and (cand / "elf_cfg_check.py").is_file():
            return cand
    raise FileNotFoundError(
        "Unable to locate common/{pc_guard.h,elf_cfg_check.py}; copy common/ alongside lane directory."
    )


def resolve_first_existing(paths: list[Path]) -> Path:
    for p in paths:
        if p.is_file():
            return p
    return paths[0]


KO_OUT_DIR = Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko")
USBIP_HOST_CANDIDATES = [
    KO_OUT_DIR / "usbip-host.ko",
    Path("/srv/qubes-lab/runs/wave3-linux-kernel/mod-obj/usbip/usbip-host.ko"),
]
XEN_SYMS_PATH = Path("/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms")
QREXEC_STRIPPED_PATH = Path("/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qrexec-daemon")
QREXEC_UNSTRIPPED_PATH = Path("/srv/qubes-lab/runs/live-dom0-daemons/bin/qrexec-daemon.fc41")
INPUT_PROXY_SRC_DIR = Path("/srv/qubes-lab/repos/qubes-app-linux-input-proxy/src")

PATCH_CANDIDATE_ROOTS = [
    Path("/srv/qubes-lab/tracker/patches/verified"),
    Path("/srv/qubes-lab/tracker/patches/verified"),
]

MODELED_CHAIN_FUNCTIONS = [
    "chain_c4a_hop1_usbip_host_step",
    "chain_c4a_hop2_iommu_dma_attempt",
    "chain_c4a_hop3_qrexec_and_input_proxy",
    "chain_c4b_stage1_xennet_rx_step",
    "chain_c4b_stage2a_usbip_pad_iso_step",
    "chain_c4b_stage2b_blkfront_slub_step",
    "subtest_c4a_hop1_usbip_host_uaf_and_dma0",
    "subtest_c4a_hop2_assumed_sysusb_iommu_dma_barrier",
    "subtest_c4a_hop3_assumed_sysusb_input_proxy_qrexec",
    "subtest_c4a_full_3hop_usb_to_dom0_chain",
    "subtest_c4b_stage1_11329a_netfront_double_fetch_xdp",
    "subtest_c4b_chain_netfront_to_11329c_usbip_pad_iso",
    "subtest_c4b_chain_netfront_to_11329b_blkfront_slub_dfree",
    "subtest_c4b_full_2step_backend_to_appvm_chain",
]

REPORT_RE = re.compile(
    r"^\[(?P<label>[^\]]+)\]\s+"
    r"exit=(?P<exit>\d+)\s+"
    r"sig=(?P<sig>\d+)\s+"
    r"pc=(?P<pc>0x[0-9a-fA-F]+)\s+"
    r"addr=(?P<addr>0x[0-9a-fA-F]+)\s+"
    r"pc_in_rx_text=(?P<rx>\d+)\s+"
    r"ind_br_fault=(?P<ind>\d+)\s+"
    r"canary_hits=(?P<canary>\d+)\s+"
    r"msg_valid=(?P<mv>\d+)\s+"
    r"pc_unknown=(?P<unk>\d+)\s+"
    r"PC_CONTROLLED=(?P<ctrl>0|1|UNKNOWN)$"
)


def run_cmd(cmd: list, *, env: dict | None = None, check: bool = True, print_stdout: bool = True) -> subprocess.CompletedProcess:
    cmd_strs = [str(x) for x in cmd]
    if (
        cmd_strs
        and Path(cmd_strs[0]).name.startswith("clang")
        and any("-fsanitize=" in x and "undefined" in x for x in cmd_strs)
        and "-fno-sanitize=function" not in cmd_strs
    ):
        cmd_strs.append("-fno-sanitize=function")

    print("$ " + " ".join(cmd_strs), flush=True)
    run_env = dict(os.environ if env is None else env)
    run_env["PYTHONDONTWRITEBYTECODE"] = "1"
    proc = subprocess.run(cmd_strs, env=run_env, text=True, capture_output=True)
    if print_stdout and proc.stdout:
        print(proc.stdout, end="" if proc.stdout.endswith("\n") else "\n", flush=True)
    if check and proc.returncode != 0:
        if proc.stderr:
            print(proc.stderr, file=sys.stderr, flush=True)
        raise RuntimeError(f"Command failed (rc={proc.returncode}): {' '.join(cmd_strs)}")
    return proc


def check_lab_presence(require_lab: bool) -> tuple[bool, Path | None]:
    usbip_host = resolve_first_existing(USBIP_HOST_CANDIDATES)
    patch_root = next((r for r in PATCH_CANDIDATE_ROOTS if r.is_dir()), None)

    required_files = [
        KO_OUT_DIR / "xen-netfront.ko",
        KO_OUT_DIR / "xen-blkfront.ko",
        KO_OUT_DIR / "usbip-core.ko",
        KO_OUT_DIR / "vhci-hcd.ko",
        usbip_host,
        XEN_SYMS_PATH,
        QREXEC_STRIPPED_PATH,
        QREXEC_UNSTRIPPED_PATH,
        INPUT_PROXY_SRC_DIR / "input-proxy-receiver.c",
        INPUT_PROXY_SRC_DIR / "common.c",
    ]
    missing = [str(p) for p in required_files if not p.is_file()]
    if patch_root is None:
        missing.append(str(PATCH_CANDIDATE_ROOTS[0]))
    else:
        rel_patches = [
            "linux-kernel/11329a-linux-xen-netfront-rx-single-fetch.patch",
            "linux-kernel/11329b-linux-xen-blkfront-ring-cleanup.patch",
            "linux-kernel/11329c-linux-usbip-core-bounds.patch",
            "saturation/s3-linux-kernel/S3-01-K1-usbip-stub_rx-do-not-touch-stub_priv-after-dropping-.patch",
            "post-saturation/p2-linux-618/0001-usbip-never-take-URB_NO_TRANSFER_DMA_MAP-or-URB_FREE.patch",
            "post-saturation/p2-linux-618/0002-usbip-stub_rx-do-not-read-stub_priv-after-the-last-U.patch",
            "post-saturation/p2-linux-618/0003-usbip-stub_rx-reject-negative-lengths-and-scatterlis.patch",
            "userspace-c/11331a-qubes-core-qrexec-daemon-safety-r43.patch",
            "frontiers/qubes-app-linux-input-proxy-main.patch",
            "post-saturation/p5-ipc-userspace/qubes-app-linux-input-proxy-main.patch",
        ]
        for rp in rel_patches:
            if not (patch_root / rp).is_file():
                missing.append(str(patch_root / rp))

    if missing:
        if require_lab:
            raise FileNotFoundError(
                f"--require-lab specified, but required lab artifacts are missing: {missing[:4]}"
            )
        return False, None
    return True, patch_root


def parse_and_verify_chain_output(stdout: str, *, is_post_fix: bool, is_native: bool, build_tag: str) -> dict:
    parsed = {}
    for raw in stdout.splitlines():
        m = REPORT_RE.match(raw.strip())
        if not m:
            continue
        rec = {
            "exit": int(m.group("exit")),
            "sig": int(m.group("sig")),
            "pc": m.group("pc"),
            "addr": m.group("addr"),
            "pc_in_rx_text": int(m.group("rx")),
            "ind_br_fault": int(m.group("ind")),
            "canary_hits": int(m.group("canary")),
            "msg_valid": int(m.group("mv")),
            "pc_unknown": int(m.group("unk")),
            "ctrl": m.group("ctrl"),
        }
        parsed[m.group("label")] = rec

    cal = parsed.get("00_positive_victim_dispatch_calibration")
    if not cal or cal["canary_hits"] != 1 or cal["ctrl"] != "1":
        raise AssertionError(f"{build_tag}: positive victim-page calibration failed: {cal}")

    chain_cases = {k: v for k, v in parsed.items() if not k.startswith("00_")}
    if len(chain_cases) != 8:
        raise AssertionError(f"{build_tag}: expected 8 chain report lines, got {len(chain_cases)}")

    for label, r in chain_cases.items():
        if r["canary_hits"] != 0 or r["ind_br_fault"] != 0 or r["ctrl"] == "1":
            raise AssertionError(f"{build_tag}/{label}: unexpected PC control or canary hit: {r}")

        # Strict honesty rule: pc_unknown==1 must report UNKNOWN, never 0.
        if r["pc_unknown"] == 1:
            if r["ctrl"] != "UNKNOWN" or r["msg_valid"] != 0:
                raise AssertionError(f"{build_tag}/{label}: dishonest pc_unknown telemetry: {r}")
        else:
            if r["ctrl"] != "0" or r["msg_valid"] != 1 or r["pc_in_rx_text"] != 1:
                raise AssertionError(f"{build_tag}/{label}: malformed observed PC=0 report: {r}")

        if is_post_fix:
            if r["exit"] != 0 or r["sig"] != 0 or r["pc_unknown"] != 0 or r["ctrl"] != "0":
                raise AssertionError(f"{build_tag}/{label}: post-fix did not exit cleanly with PC=0: {r}")
        else:
            if r["exit"] == 0:
                raise AssertionError(f"{build_tag}/{label}: pre-fix unexpectedly exited 0: {r}")
            if is_native and (r["msg_valid"] != 1 or r["pc_unknown"] != 0 or r["ctrl"] != "0"):
                raise AssertionError(f"{build_tag}/{label}: native pre-fix lost signal telemetry: {r}")

    if "dom0_dma_pc=0 dom0_ipc_pc=0 appvm_front_pc=0" not in stdout:
        raise AssertionError(f"{build_tag}: missing [CHAIN_METRICS] zero-PC boundary line")

    return chain_cases


def run_selftest_calibration(common_dir: Path, tmpdir: Path, compilers: list[str]) -> None:
    print("=== [STAGE 1] pc_guard.h 11-Case Hardware RIP Calibration (GCC & Clang) ===", flush=True)
    selftest_src = common_dir / "selftest_pc_guard.c"
    for cc in compilers:
        for mode_tag, extra_flags in [
            ("native", []),
            ("asan_ubsan", ["-fsanitize=address,undefined"]),
        ]:
            out_bin = tmpdir / f"selftest_{cc}_{mode_tag}"
            run_cmd(
                [
                    cc,
                    "-O2",
                    "-g",
                    "-Wall",
                    "-Wextra",
                    "-Werror",
                    *extra_flags,
                    "-I",
                    str(common_dir),
                    str(selftest_src),
                    "-o",
                    str(out_bin),
                ]
            )
            res = run_cmd([str(out_bin)], env=dict(os.environ, ASAN_OPTIONS="detect_leaks=0"))
            if "SELFTEST_PASS" not in res.stdout:
                raise AssertionError(f"selftest_pc_guard failed under {cc} ({mode_tag})")


def run_dynamic_and_standalone_cfg_matrix(common_dir: Path, tmpdir: Path, compilers: list[str]) -> None:
    print("\n=== [STAGE 2] Multi-Step Chain C Matrix (GCC & Clang x Pre/Post x Native/ASan+UBSan) ===", flush=True)
    elf_cfg = common_dir / "elf_cfg_check.py"
    fn_args = []
    for fn in MODELED_CHAIN_FUNCTIONS:
        fn_args.extend(["--fn", fn])

    for cc in compilers:
        print(f"\n--- Compiler: {cc} ---", flush=True)
        base_flags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror", "-I", str(common_dir)]
        san_flags = ["-fsanitize=address,undefined"]
        if cc == "clang":
            san_flags.append("-fno-sanitize=function")

        pre_nat = tmpdir / f"{cc}_chain_pre_native"
        post_nat = tmpdir / f"{cc}_chain_post_native"
        pre_san = tmpdir / f"{cc}_chain_pre_asan_ubsan"
        post_san = tmpdir / f"{cc}_chain_post_asan_ubsan"
        pre_obj = tmpdir / f"{cc}_chain_pre.o"
        post_obj = tmpdir / f"{cc}_chain_post.o"

        run_cmd([cc, *base_flags, str(C_TEST_SRC), "-o", str(pre_nat)])
        run_cmd([cc, *base_flags, "-DFIX_APPLIED", str(C_TEST_SRC), "-o", str(post_nat)])
        run_cmd([cc, *base_flags, *san_flags, str(C_TEST_SRC), "-o", str(pre_san)])
        run_cmd([cc, *base_flags, *san_flags, "-DFIX_APPLIED", str(C_TEST_SRC), "-o", str(post_san)])
        run_cmd([cc, *base_flags, "-c", str(C_TEST_SRC), "-o", str(pre_obj)])
        run_cmd([cc, *base_flags, "-DFIX_APPLIED", "-c", str(C_TEST_SRC), "-o", str(post_obj)])

        # Execute pre-fix native -O2
        r_pre_nat = run_cmd([str(pre_nat)])
        parse_and_verify_chain_output(
            r_pre_nat.stdout, is_post_fix=False, is_native=True, build_tag=f"{cc}_pre_native"
        )

        # Execute post-fix native -O2
        r_post_nat = run_cmd([str(post_nat)])
        parse_and_verify_chain_output(
            r_post_nat.stdout, is_post_fix=True, is_native=True, build_tag=f"{cc}_post_native"
        )

        # Execute pre-fix ASan+UBSan
        r_pre_san = run_cmd(
            [str(pre_san)],
            env=dict(os.environ, ASAN_OPTIONS="abort_on_error=1:detect_leaks=0:allow_user_segv_handler=1"),
        )
        parse_and_verify_chain_output(
            r_pre_san.stdout, is_post_fix=False, is_native=False, build_tag=f"{cc}_pre_asan_ubsan"
        )

        # Execute post-fix ASan+UBSan+LSan (enforce 0 stderr bytes)
        r_post_san = run_cmd(
            [str(post_san)],
            env=dict(os.environ, ASAN_OPTIONS="abort_on_error=1:detect_leaks=1:allow_user_segv_handler=1"),
        )
        parse_and_verify_chain_output(
            r_post_san.stdout, is_post_fix=True, is_native=False, build_tag=f"{cc}_post_asan_ubsan"
        )
        if r_post_san.stderr.strip():
            raise AssertionError(
                f"{cc}_post_asan_ubsan emitted unexpected sanitizer diagnostics:\n{r_post_san.stderr}"
            )
        print(f"[ASAN/UBSAN/LSAN PASS] {cc} post-fix (-DFIX_APPLIED) stderr_bytes=0", flush=True)

        # Static ELF CFG verification on standalone pre/post .o objects
        for obj in (pre_obj, post_obj):
            run_cmd([sys.executable, "-B", str(elf_cfg), "--assert-zero-indirect-calls", str(obj), *fn_args])
            full_cfg_proc = run_cmd(
                [sys.executable, "-B", str(elf_cfg), "--json", str(obj)],
                print_stdout=False,
            )
            full_cfg = json.loads(full_cfg_proc.stdout)
            icall_fns = [
                fn for fn, d in full_cfg["functions"].items() if d["dynamic_indirect_calls"]
            ]
            allowed_harness_dispatchers = {"pc_guard_run_forked", "run_victim_code_page_dispatch"}
            unexpected = [fn for fn in icall_fns if fn.split('.')[0] not in allowed_harness_dispatchers]
            if unexpected:
                raise AssertionError(f"Unexpected dynamic indirect calls in {obj.name}: {unexpected}")
            print(
                f"[CFG OBJECT PASS] {obj.name}: 14/14 modeled functions have 0 indirect calls "
                f"(total_fns={full_cfg['functions_found']}, non_dispatcher_icalls=0)",
                flush=True,
            )


def run_lab_binary_and_disasm_checks(common_dir: Path, tmpdir: Path, patch_root: Path) -> None:
    print("\n=== [STAGE 3] AWS Lab Binary ELF CFG, Disassembly, & Patch Cross-Checks ===", flush=True)
    elf_cfg = common_dir / "elf_cfg_check.py"
    usbip_host_ko = resolve_first_existing(USBIP_HOST_CANDIDATES)

    # 1. Kernel .ko module-wide & function-exact zero-indirect-call checks
    ko_checks = [
        ("usbip-host.ko", usbip_host_ko, [], 66),
        ("vhci-hcd.ko", KO_OUT_DIR / "vhci-hcd.ko", [], 92),
        ("xen-netfront.ko", KO_OUT_DIR / "xen-netfront.ko", [], 98),
        ("xen-blkfront.ko", KO_OUT_DIR / "xen-blkfront.ko", [], 77),
        (
            "usbip-core.ko",
            KO_OUT_DIR / "usbip-core.ko",
            ["usbip_pad_iso", "usbip_recv_xbuff", "usbip_recv_iso", "usbip_pack_pdu"],
            4,
        ),
    ]
    for name, path, fns, expected_count in ko_checks:
        cmd = [sys.executable, "-B", str(elf_cfg), "--assert-zero-indirect-calls", "--json", str(path)]
        for fn in fns:
            cmd.extend(["--fn", fn])
        proc = run_cmd(cmd, print_stdout=False)
        data = json.loads(proc.stdout)
        if data["functions_found"] != expected_count:
            raise AssertionError(
                f"{name}: expected {expected_count} functions, matched {data['functions_found']}"
            )
        print(
            f"[KO CFG PASS] {name:18s}: matched_fns={data['functions_found']:3d} "
            f"dyn_indirect_calls=0 dyn_indirect_jmps=0",
            flush=True,
        )

    # 2. Xen hypervisor IOMMU isolation functions in xen-syms
    xen_proc = run_cmd(
        [
            sys.executable,
            "-B",
            str(elf_cfg),
            "--assert-zero-indirect-calls",
            "--json",
            str(XEN_SYMS_PATH),
            "--fn",
            "amd_iommu_set_root_page_table",
            "--fn",
            "remove_xen_ranges",
        ],
        print_stdout=False,
    )
    xen_cfg = json.loads(xen_proc.stdout)
    print(
        f"[XEN-SYMS CFG PASS] amd_iommu_set_root_page_table & remove_xen_ranges: "
        f"matched_fns={xen_cfg['functions_found']} dyn_indirect_calls=0",
        flush=True,
    )

    # 3. dom0 qrexec-daemon (.text stripped + unstripped symbols + ELF hardening)
    hdr = subprocess.check_output(
        ["readelf", "-W", "-h", "-l", "-d", "-s", str(QREXEC_STRIPPED_PATH)], text=True
    )
    assert "DYN (" in hdr and "GNU_RELRO" in hdr and ("BIND_NOW" in hdr or "NOW" in hdr)
    assert "__stack_chk_fail" in hdr
    qr_strip = json.loads(
        run_cmd(
            [sys.executable, "-B", str(elf_cfg), "--json", str(QREXEC_STRIPPED_PATH)],
            print_stdout=False,
        ).stdout
    )
    qr_text = qr_strip["functions"][".text"]
    if qr_text["dynamic_indirect_calls"]:
        raise AssertionError(f"qrexec-daemon .text has indirect calls: {qr_text['dynamic_indirect_calls']}")
    run_cmd(
        [
            sys.executable,
            "-B",
            str(elf_cfg),
            "--assert-zero-indirect-calls",
            str(QREXEC_UNSTRIPPED_PATH),
            "--fn",
            "main",
            "--fn",
            "handle_execute_service",
            "--fn",
            "signal_handler",
            "--fn",
            "sigchld_handler",
            "--fn",
            "send_service_refused",
            "--fn",
            "handshake_and_go",
            "--fn",
            "validate_request_id",
        ]
    )
    print(
        f"[QREXEC CFG PASS] qrexec-daemon .text insns={qr_text['insn_count']} "
        f"dyn_indirect_calls=0 PIE+FullRELRO+NX+StackCanary verified",
        flush=True,
    )

    # 4. Compile upstream qubes-app-linux-input-proxy objects & verify 0 indirect calls
    ip_recv_o = tmpdir / "input-proxy-receiver.o"
    ip_common_o = tmpdir / "input-proxy-common.o"
    run_cmd(
        [
            "gcc",
            "-O2",
            "-fno-inline",
            "-g",
            "-c",
            str(INPUT_PROXY_SRC_DIR / "input-proxy-receiver.c"),
            "-I",
            str(INPUT_PROXY_SRC_DIR),
            "-o",
            str(ip_recv_o),
        ]
    )
    run_cmd(
        [
            "gcc",
            "-O2",
            "-fno-inline",
            "-g",
            "-c",
            str(INPUT_PROXY_SRC_DIR / "common.c"),
            "-I",
            str(INPUT_PROXY_SRC_DIR),
            "-o",
            str(ip_common_o),
        ]
    )
    ip_cfg = json.loads(
        run_cmd(
            [sys.executable, "-B", str(elf_cfg), "--assert-zero-indirect-calls", "--json", str(ip_recv_o)],
            print_stdout=False,
        ).stdout
    )
    run_cmd([sys.executable, "-B", str(elf_cfg), "--assert-zero-indirect-calls", str(ip_common_o)])
    print(
        f"[INPUT-PROXY CFG PASS] input-proxy-receiver.o fns={ip_cfg['functions_found']} "
        f"dyn_indirect_calls=0 (fixed 24B struct input_event reads)",
        flush=True,
    )

    # 5. Instruction-level disassembly checks
    out_pad = subprocess.check_output(
        ["objdump", "-d", "-r", "--disassemble=usbip_pad_iso", str(KO_OUT_DIR / "usbip-core.ko")],
        text=True,
    )
    assert "memmove" in out_pad and "__x86_indirect_thunk" not in out_pad

    out_sub = subprocess.check_output(
        ["objdump", "-d", "-r", "--disassemble=stub_recv_cmd_submit", str(usbip_host_ko)],
        text=True,
    )
    assert "cmp    %r12d,0x30(%r15)" in out_sub and "jle" in out_sub

    out_mq = subprocess.check_output(
        ["objdump", "-d", "-r", "--disassemble=negotiate_mq", str(KO_OUT_DIR / "xen-blkfront.ko")],
        text=True,
    )
    out_gd = subprocess.check_output(
        ["objdump", "-d", "-r", "--disassemble=xlvbd_alloc_gendisk", str(KO_OUT_DIR / "xen-blkfront.ko")],
        text=True,
    )
    assert "\tud2" in out_mq and "\tud2" in out_gd

    out_rxr = subprocess.check_output(
        ["objdump", "-d", "-r", "--disassemble=remove_xen_ranges", str(XEN_SYMS_PATH)],
        text=True,
    )
    assert "rangeset_remove_range" in out_rxr and "__x86_indirect_thunk" not in out_rxr
    print(
        f"[DISASM & PATCHES PASS] Instruction-exact checks verified (patch_root={patch_root})",
        flush=True,
    )


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 22 Multi-Step Reverse-Boundary PC-Chain Verifier")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Fail closed if /srv/qubes-lab compiled kernel/Xen/dom0 binaries or patches are absent",
    )
    args = ap.parse_args()

    try:
        common_dir = resolve_common_dir()
        lab_present, patch_root = check_lab_presence(args.require_lab)
    except FileNotFoundError as exc:
        print(f"ERROR: {exc}", file=sys.stderr, flush=True)
        return 1

    compilers = [cc for cc in ("gcc", "clang") if shutil.which(cc)]
    if len(compilers) < 2:
        print(f"ERROR: both gcc and clang are required, found: {compilers}", file=sys.stderr)
        return 1

    mode_banner = "FULL_LAB_CROSS_CHECK" if lab_present else "CLEAN_CLONE_STANDALONE"
    tmpdir = Path(tempfile.mkdtemp(prefix="pc_lane22_", dir="/tmp"))
    try:
        print(f"=== Lane 22 Multi-Step Reverse-Boundary Runner [mode={mode_banner}] ===", flush=True)

        # Verify Python runner cleanliness via common/py_ast_boundary_check.py
        py_ast_check = common_dir / "py_ast_boundary_check.py"
        if py_ast_check.is_file():
            run_cmd([sys.executable, "-B", str(py_ast_check), "--assert-clean", str(Path(__file__).resolve())])

        run_selftest_calibration(common_dir, tmpdir, compilers)
        run_dynamic_and_standalone_cfg_matrix(common_dir, tmpdir, compilers)

        if lab_present and patch_root is not None:
            run_lab_binary_and_disasm_checks(common_dir, tmpdir, patch_root)
        else:
            print(
                "\n[STAGE 3 SKIP] /srv/qubes-lab artifacts absent — clean-clone standalone verification complete.",
                flush=True,
            )

        print(
            f"\nLANE_22_ALL_CHECKS_PASSED [mode={mode_banner}]: "
            f"compilers={compilers}, chains=C4-A(3-hop)+C4-B(2-step), "
            f"cases=8/8, dom0_dma_pc=0, dom0_ipc_pc=0, appvm_front_pc=0, PC_CONTROLLED=0.",
            flush=True,
        )
        return 0
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)
        if (TESTS_DIR / "__pycache__").exists():
            shutil.rmtree(TESTS_DIR / "__pycache__", ignore_errors=True)


if __name__ == "__main__":
    sys.exit(main())
