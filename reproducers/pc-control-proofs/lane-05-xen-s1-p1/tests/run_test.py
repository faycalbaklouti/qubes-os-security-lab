#!/usr/bin/env python3
"""
Lane 05 (lane-05-xen-s1-p1): Standalone & AWS Xen 4.19.6 Binary Verification Runner
for Advisories 37-MEDIUM (s1-xen-boot, 20 patches) and 45-MEDIUM (p1-xen-419, 18 patches).

Strictly non-weaponized: compiles and executes test_pc_xen_s1_p1.c under raw
pc_guard hardware fault-site mode and ASan/UBSan mode (GCC & Clang when present),
runs static ELF CFG checks via common/elf_cfg_check.py, and (when AWS artifacts
are present) verifies the real Xen 4.19.6 xen-syms builds, Trace 40 verbatim
machine instructions, and all 38 patch SHA-256 digests.
"""

import argparse
import hashlib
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
COMMON_DIR = TESTS_DIR.parents[1] / "common"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
PC_GUARD_H = COMMON_DIR / "pc_guard.h"
C_HARNESS = TESTS_DIR / "test_pc_xen_s1_p1.c"

AWS_WAVE4_XEN_SYMS = Path("/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms")
AWS_P1B_BASE_XEN_SYMS = Path("/srv/qubes-lab/runs/post-sat-20261204/p1b-xen-rest/build/baseline-p11/xen-syms")
AWS_P1B_POST_XEN_SYMS = Path("/srv/qubes-lab/runs/post-sat-20261204/p1b-xen-rest/build/patched/xen-syms")
AWS_S1B_PRE_XEN_SYMS = Path("/srv/qubes-lab/runs/saturation-20261204/verify-opus-s1b/build/hv-pre-rel/xen-syms")
AWS_S1B_POST_XEN_SYMS = Path("/srv/qubes-lab/runs/saturation-20261204/verify-opus-s1b/build/hv-post-rel/xen-syms")
AWS_S1_PRE_XEN_SYMS = Path("/srv/qubes-lab/runs/saturation-20261204/lane-s1/build/xen-prefix/xen/xen-syms")
AWS_S1_POST_XEN_SYMS = Path("/srv/qubes-lab/runs/saturation-20261204/lane-s1/build/xen-postfix/xen/xen-syms")
AWS_P1_PRE_XEN_SYMS = Path("/srv/qubes-lab/runs/post-sat-20261204/p1-xen/build/prefix/xen-syms")
AWS_P1_POST_XEN_SYMS = Path("/srv/qubes-lab/runs/post-sat-20261204/p1-xen/build/final/xen-syms")

AWS_TRACE_40 = Path(
    "/srv/qubes-lab/tracker/traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt"
)
AWS_S1_PATCH_DIR = Path("/srv/qubes-lab/tracker/patches/verified/saturation/s1-xen-boot")
AWS_P1_PATCH_DIR = Path("/srv/qubes-lab/tracker/patches/verified/post-saturation/p1-xen-419")

STANDALONE_ZERO_INDIRECT_FNS = [
    "vioapic_write",
    "vioapic_read",
    "vpic_ioport_read",
    "vpic_ioport_write",
    "vpic_intack",
    "pt_irq_vector",
    "pt_irq_create_bind",
    "pt_irq_destroy_bind",
    "hvm_dirq_assist",
    "vioapic_update_EOI",
    "msixtbl_addr_to_desc_step",
    "msixtbl_write",
    "msi_free_irq",
    "bunzip2_decode_rle_stream",
    "xen_lz4_uncompress",
    "xen_unlz4_hv",
    "do_domctl_createdomain",
]

XEN_SYMS_ZERO_INDIRECT_FNS = [
    "vioapic_write",
    "vioapic_read",
    "vpic_intercept_pic_io",
    "vpic_intack",
    "dpci_softirq",
    "domain_get_irq_dpci",
    "free_hvm_irq_dpci",
    "hvm_do_IRQ_dpci",
    "hvm_dpci_eoi",
    "hvm_dpci_msi_eoi",
    "vioapic_update_EOI",
    "__hvm_pci_intx_assert",
    "__hvm_pci_intx_deassert",
    "hvm_pci_intx_assert",
    "hvm_pci_intx_deassert",
    "msixtbl_addr_to_desc",
    "msixtbl_write",
    "do_domctl",
]


def run_cmd(cmd, *, check=True):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    proc = subprocess.run(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    out = proc.stdout.decode("utf-8", errors="replace")
    err = proc.stderr.decode("utf-8", errors="replace")
    if check and proc.returncode != 0:
        raise RuntimeError(
            f"Command failed (rc={proc.returncode}): {" ".join(map(str, cmd))}\n"
            f"STDOUT:\n{out}\nSTDERR:\n{err}"
        )
    return proc.returncode, out, err


def run_elf_cfg_json(binary: Path, fns, *, assert_zero=True):
    cmd = [sys.executable, str(ELF_CFG_CHECK), str(binary), "--json"]
    if assert_zero:
        cmd.append("--assert-zero-indirect-calls")
    for fn in fns:
        cmd.extend(["--fn", fn])
    _, out, _ = run_cmd(cmd, check=True)
    data = json.loads(out)
    if assert_zero:
        for fn_name, rec in data["functions"].items():
            if rec["dynamic_indirect_calls"] or rec["dynamic_indirect_jmps"]:
                raise AssertionError(
                    f"Unexpected dynamic indirect branch in {binary}:{fn_name}: {rec}"
                )
    return data


def verify_sha256sums_file(patch_dir: Path, expected_count: int) -> dict:
    sums_file = patch_dir / "SHA256SUMS.txt"
    if not sums_file.is_file():
        raise FileNotFoundError(f"Missing {sums_file}")
    verified = {}
    for raw in sums_file.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line:
            continue
        parts = line.split()
        if len(parts) < 2:
            continue
        exp_hash = parts[0]
        fname = parts[-1].lstrip("*")
        fpath = patch_dir / fname
        if not fpath.is_file():
            raise FileNotFoundError(f"Missing patch file {fpath}")
        got_hash = hashlib.sha256(fpath.read_bytes()).hexdigest()
        if got_hash != exp_hash:
            raise AssertionError(f"SHA-256 mismatch for {fpath}: {got_hash} != {exp_hash}")
        verified[fname] = got_hash
    if len(verified) < expected_count:
        raise AssertionError(
            f"Expected {expected_count} patches in {sums_file}, verified {len(verified)}"
        )
    return verified


def pick_compilers():
    cc_env = os.environ.get("CC")
    if cc_env and shutil.which(cc_env):
        return [cc_env]
    found = [c for c in ("gcc", "clang") if shutil.which(c)]
    if not found and shutil.which("cc"):
        found = ["cc"]
    if not found:
        raise RuntimeError("No C compiler (gcc/clang/cc) found in PATH")
    return found


def parse_pc_guard_lines(output: str) -> dict:
    line_re = re.compile(
        r"^\[([^\]]+)\]\s+exit=(\d+)\s+sig=(\d+)\s+pc=(0x[0-9a-fA-F]+)\s+"
        r"addr=(0x[0-9a-fA-F]+)\s+pc_in_rx_text=(\d+)\s+ind_br_fault=(\d+)\s+"
        r"canary_hits=(\d+)\s+msg_valid=(\d+)\s+pc_unknown=(\d+)\s+PC_CONTROLLED=(0|1|UNKNOWN)$"
    )
    parsed = {}
    for line in output.splitlines():
        m = line_re.match(line.strip())
        if m:
            parsed[m.group(1)] = {
                "exit": int(m.group(2)),
                "sig": int(m.group(3)),
                "pc": m.group(4),
                "addr": m.group(5),
                "pc_in_rx_text": int(m.group(6)),
                "ind_br_fault": int(m.group(7)),
                "canary_hits": int(m.group(8)),
                "msg_valid": int(m.group(9)),
                "pc_unknown": int(m.group(10)),
                "pc_controlled": 1 if m.group(11) == "1" else 0,
                "pc_ctrl_token": m.group(11),
            }
    return parsed


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 05 (Xen S1 + P1) PC-control & patch proof runner")
    ap.add_argument("--require-lab", action="store_true", help="Require AWS lab artifacts")
    ap.add_argument("--aws-verify", action="store_true", help="Require AWS xen-syms & patch verification")
    ap.add_argument("--standalone-only", action="store_true", help="Skip AWS xen-syms checks even if present")
    ap.add_argument("--emit-json", type=Path, default=None, help="Write structured JSON verification summary")
    args = ap.parse_args()

    for req in (PC_GUARD_H, ELF_CFG_CHECK, C_HARNESS):
        if not req.is_file():
            raise FileNotFoundError(f"Required file missing: {req}")

    compilers = pick_compilers()
    summary = {
        "lane": "lane-05-xen-s1-p1",
        "advisories": ["37-MEDIUM", "45-MEDIUM"],
        "compilers": compilers,
        "standalone": {},
        "aws_xen_syms_verify": {"performed": False},
    }

    with tempfile.TemporaryDirectory(prefix="pc_lane05_", dir="/tmp") as tmp_s:
        tmpdir = Path(tmp_s)

        for cc in compilers:
            print(f"=== Compiler Toolchain: {cc} ===")
            base_cflags = [cc, "-O2", "-g", "-Wall", "-Wextra", "-Werror"]

            print(f"[1/5] ({cc}) Standalone .o compilation & Static ELF CFG Proof")
            pre_o = tmpdir / f"{cc}_pre.o"
            post_o = tmpdir / f"{cc}_post.o"
            run_cmd(base_cflags + ["-c", str(C_HARNESS), "-o", str(pre_o)])
            run_cmd(base_cflags + ["-DFIX_APPLIED", "-c", str(C_HARNESS), "-o", str(post_o)])

            cfg_pre = run_elf_cfg_json(pre_o, STANDALONE_ZERO_INDIRECT_FNS, assert_zero=True)
            cfg_post = run_elf_cfg_json(post_o, STANDALONE_ZERO_INDIRECT_FNS, assert_zero=True)

            # Verify bunzip2_get_bits has at most 1 indirect call (caller-supplied bd->fill, may devirtualize under LTO/IPO)
            cfg_bzg = run_elf_cfg_json(pre_o, ["bunzip2_get_bits"], assert_zero=False)
            bzg_icalls = sum(len(v["dynamic_indirect_calls"]) for v in cfg_bzg["functions"].values())
            if bzg_icalls > 1:
                raise AssertionError(f"Expected <=1 bd->fill indirect call in bunzip2_get_bits, got {bzg_icalls}")

            # Positive sensitivity check: external-linkage lane05_cfg_positive_control invokes cb() indirectly
            cfg_pos = run_elf_cfg_json(pre_o, ["lane05_cfg_positive_control"], assert_zero=False)
            pos_icalls = sum(
                len(v["dynamic_indirect_calls"]) + len(v["dynamic_indirect_jmps"])
                for v in cfg_pos["functions"].values()
            )
            if pos_icalls < 1:
                raise AssertionError(f"Positive CFG calibration failed on {pre_o}:lane05_cfg_positive_control")

            print(
                f"  PASS: {cc} pre.o ({cfg_pre["functions_found"]} fns) & post.o "
                f"({cfg_post["functions_found"]} fns) have 0 dynamic indirect calls/jmps "
                f"(positive control lane05_cfg_positive_control indirect_calls={pos_icalls})"
            )

            print(f"[2/5] ({cc}) Pre-fix pc_guard Hardware Fault-Site & Canary-Poison Proof")
            pre_raw = tmpdir / f"{cc}_test_pre_raw"
            run_cmd(base_cflags + [str(C_HARNESS), "-o", str(pre_raw)])
            _, pre_raw_out, _ = run_cmd([str(pre_raw)], check=True)
            for line in pre_raw_out.strip().splitlines():
                print(f"  {line}")
            pre_recs = parse_pc_guard_lines(pre_raw_out)
            if len(pre_recs) != 14:
                raise AssertionError(f"Expected 14 subtest records, got {len(pre_recs)}")

            for k in (
                "p1_0012_vioapic_write_straddle_cr2_0x18",
                "p1_0012_vioapic_write_load_cr2_0x18",
                "p1_0012_vioapic_read_load_cr2_0x18",
            ):
                r = pre_recs[k]
                if r["sig"] != 11 or r["addr"] != "0x18" or r["pc_in_rx_text"] != 1 or r["pc_controlled"] != 0:
                    raise AssertionError(f"Unexpected vioapic cr2=0x18 report for {k}: {r}")

            r_vpic = pre_recs["p1_0001_vpic_poll_race_bug_on_ud2"]
            if r_vpic["sig"] != 4 or r_vpic["pc_in_rx_text"] != 1 or r_vpic["pc_controlled"] != 0:
                raise AssertionError(f"Unexpected vPIC ud2 SIGILL report: {r_vpic}")

            for name, rec in pre_recs.items():
                if rec["canary_hits"] != 0 or rec["pc_controlled"] != 0:
                    raise AssertionError(f"Unexpected canary/PC control in {name}: {rec}")

            print(f"[3/5] ({cc}) Post-fix (-DFIX_APPLIED) pc_guard Execution Proof")
            post_raw = tmpdir / f"{cc}_test_post_raw"
            run_cmd(base_cflags + ["-DFIX_APPLIED", str(C_HARNESS), "-o", str(post_raw)])
            _, post_raw_out, _ = run_cmd([str(post_raw)], check=True)
            for line in post_raw_out.strip().splitlines():
                print(f"  {line}")
            post_recs = parse_pc_guard_lines(post_raw_out)
            if len(post_recs) != 14:
                raise AssertionError(f"Expected 14 post-fix records, got {len(post_recs)}")
            for name, rec in post_recs.items():
                if rec["exit"] != 0 or rec["sig"] != 0 or rec["canary_hits"] != 0 or rec["pc_controlled"] != 0:
                    raise AssertionError(f"Post-fix failure in {name}: {rec}")

            print(f"[4/5] ({cc}) ASan/UBSan Pre-fix OOB/UAF Detection -> Post-fix Zero-Error Proof")
            pre_asan = tmpdir / f"{cc}_test_pre_asan"
            post_asan = tmpdir / f"{cc}_test_post_asan"
            run_cmd(base_cflags + ["-fsanitize=address,undefined", str(C_HARNESS), "-o", str(pre_asan)])
            run_cmd(
                base_cflags
                + ["-fsanitize=address,undefined", "-fno-sanitize-recover=all", "-DFIX_APPLIED", str(C_HARNESS), "-o", str(post_asan)]
            )

            expected_diag = {
                "p1_0004_vpt_gsi20_vpic_oob": "out of bounds",
                "s1_S1B_01_bind_pt_irq_heap_oob": "AddressSanitizer: heap-buffer-overflow",
                "p1_0013_msix_list_rcu_uaf_race": "AddressSanitizer: heap-use-after-free",
                "p1_0007_bunzip2_eof_overread": "AddressSanitizer: heap-buffer-overflow",
                "p1_0008_bunzip2_run_len_overflow": "AddressSanitizer: heap-buffer-overflow",
                "p1_0011_lz4_short_chunk_overread": "AddressSanitizer: heap-buffer-overflow",
                "p1_0011_lz4_multichunk_overflow": "AddressSanitizer: heap-buffer-overflow",
            }
            asan_case_results = {}
            for case_name, needle in expected_diag.items():
                rc_c, out_c, err_c = run_cmd([str(pre_asan), case_name], check=True)
                if needle not in err_c:
                    raise AssertionError(
                        f"({cc}) Pre-fix ASan/UBSan for {case_name} missing {needle!r}:\n{err_c}"
                    )
                rec_c = parse_pc_guard_lines(out_c)[case_name]
                if rec_c["canary_hits"] != 0 or rec_c["pc_controlled"] != 0 or rec_c["exit"] == 0:
                    raise AssertionError(f"({cc}) Unexpected pre-fix ASan record for {case_name}: {rec_c}")
                asan_case_results[case_name] = {"detected": needle, "report": rec_c, "runner_rc": rc_c}
                print(f"  PASS ({cc} pre-fix ASan/UBSan): {case_name} -> {needle} (canary_hits=0, PC_CONTROLLED={rec_c['pc_ctrl_token']})")

            # Full 14-case pre-fix ASan run + full 14-case post-fix ASan (-fno-sanitize-recover=all) run
            run_cmd([str(pre_asan)], check=True)
            rc_post_a, out_post_a, err_post_a = run_cmd([str(post_asan)], check=True)
            if err_post_a.strip():
                raise AssertionError(f"({cc}) Unexpected post-fix sanitizer stderr:\n{err_post_a}")
            post_asan_recs = parse_pc_guard_lines(out_post_a)
            if len(post_asan_recs) != 14:
                raise AssertionError(f"({cc}) Expected 14 post-fix ASan records, got {len(post_asan_recs)}")
            for name, rec in post_asan_recs.items():
                if rec["exit"] != 0 or rec["sig"] != 0 or rec["canary_hits"] != 0 or rec["pc_controlled"] != 0:
                    raise AssertionError(f"({cc}) Post-fix ASan failure in {name}: {rec}")
            print(f"  PASS ({cc} post-fix ASan/UBSan -fno-sanitize-recover=all): 14/14 exit=0, 0 errors, PC_CONTROLLED=0")

            summary["standalone"][cc] = {
                "elf_cfg_pre_fns": cfg_pre["functions_found"],
                "elf_cfg_post_fns": cfg_post["functions_found"],
                "positive_control_indirect_calls": pos_icalls,
                "pre_fix_raw": pre_recs,
                "post_fix_raw": post_recs,
                "pre_fix_asan_diagnostics": asan_case_results,
                "post_fix_asan_rc": rc_post_a,
                "post_fix_asan_records": post_asan_recs,
            }

    do_aws = (not args.standalone_only) and ((args.aws_verify or args.require_lab) or AWS_P1B_BASE_XEN_SYMS.is_file())
    if (args.aws_verify or args.require_lab) and not AWS_P1B_BASE_XEN_SYMS.is_file():
        raise FileNotFoundError(f"--aws-verify requested, but {AWS_P1B_BASE_XEN_SYMS} not found")

    if do_aws:
        print("[5/5] Real AWS Xen 4.19.6 xen-syms Static ELF CFG, Disassembly, Trace 40 & Patch SHA-256 Proof")
        xen_bins = {
            "wave4_wt_xen_419": AWS_WAVE4_XEN_SYMS,
            "p1b_baseline_p11": AWS_P1B_BASE_XEN_SYMS,
            "p1b_patched_0017": AWS_P1B_POST_XEN_SYMS,
            "s1b_hv_pre_rel": AWS_S1B_PRE_XEN_SYMS,
            "s1b_hv_post_rel": AWS_S1B_POST_XEN_SYMS,
            "s1_domctl_pre": AWS_S1_PRE_XEN_SYMS,
            "s1_domctl_post": AWS_S1_POST_XEN_SYMS,
            "p1_prefix": AWS_P1_PRE_XEN_SYMS,
            "p1_final": AWS_P1_POST_XEN_SYMS,
        }
        xen_cfg_reports = {}
        for label, bpath in xen_bins.items():
            if not bpath.is_file():
                raise FileNotFoundError(f"Expected AWS xen-syms binary missing: {bpath}")
            rep = run_elf_cfg_json(bpath, XEN_SYMS_ZERO_INDIRECT_FNS, assert_zero=True)
            xen_cfg_reports[label] = {
                "path": str(bpath),
                "sha256": hashlib.sha256(bpath.read_bytes()).hexdigest(),
                "functions_matched": rep["functions_found"],
                "dynamic_indirect_calls": 0,
                "dynamic_indirect_jmps": 0,
            }
            print(
                f"  PASS (xen-syms CFG): {label} ({rep["functions_found"]} functions matched, "
                f"0 dynamic indirect calls, 0 dynamic indirect jmps)"
            )

        # Verify Trace 40 exact fault RIP & instruction bytes in p1b_baseline_p11/xen-syms
        _, dis_vioapic_pre, _ = run_cmd(
            [
                "objdump",
                "-d",
                "--start-address=0xffff82d0402c3b30",
                "--stop-address=0xffff82d0402c3bd0",
                str(AWS_P1B_BASE_XEN_SYMS),
            ]
        )
        if "ffff82d0402c3bc0:\t89 59 18" not in dis_vioapic_pre or "mov    %ebx,0x18(%rcx)" not in dis_vioapic_pre:
            raise AssertionError(f"Expected Trace 40 fault insn 89 59 18 at 0xffff82d0402c3bc0:\n{dis_vioapic_pre}")
        if "44 8b 69 18" not in dis_vioapic_pre:
            raise AssertionError("Expected pure data load mov 0x18(%rcx),%r13d in vioapic_write")

        trace40_text = AWS_TRACE_40.read_text(encoding="utf-8")
        for tok in (
            "RIP:    e008:[<ffff82d0402c3bc0>] vioapic.c#vioapic_write+0x90/0x2f0",
            "cr2: 0000000000000018",
            "64 f4 f3 ff 0f 1f 40 00 <89> 59 18 eb e2 41 8d 45 f0 8b 51 08 d1 e8 39 d0",
            "L4[0x000] = 0000000000000000",
        ):
            if tok not in trace40_text:
                raise AssertionError(f"Trace 40 missing expected token: {tok}")

        # Verify S1B-01 device <= 0x1f and intx <= 3 bounds checks in hv-post-rel/xen-syms
        _, dis_pt_post, _ = run_cmd(
            [
                "objdump",
                "-d",
                "--start-address=0xffff82d040273750",
                "--stop-address=0xffff82d040273f60",
                str(AWS_S1B_POST_XEN_SYMS),
            ]
        )
        if dis_pt_post.count("cmpb   $0x1f,0x9(%r12)") < 2 or dis_pt_post.count("cmpb   $0x3,0xa(%r12)") < 2:
            raise AssertionError("Expected device<=0x1f and intx<=3 bounds checks in both pt_irq_{create,destroy}_bind")

        s1_hashes = verify_sha256sums_file(AWS_S1_PATCH_DIR, 20)
        p1_hashes = verify_sha256sums_file(AWS_P1_PATCH_DIR, 18)
        print(
            f"  PASS: Trace 40 RIP 0xffff82d0402c3bc0 (<89> 59 18, cr2=0x18) & S1B-01 bounds checks "
            f"verified in xen-syms; {len(s1_hashes)}/20 s1-xen-boot + {len(p1_hashes)}/{len(p1_hashes)} p1-xen-419 "
            f"patch SHA-256 digests verified."
        )

        summary["aws_xen_syms_verify"] = {
            "performed": True,
            "xen_syms_cfg": xen_cfg_reports,
            "trace_40_path": str(AWS_TRACE_40),
            "trace_40_sha256": hashlib.sha256(AWS_TRACE_40.read_bytes()).hexdigest(),
            "trace_40_exact_rip_verified": "0xffff82d0402c3bc0 (vioapic_write+0x90/0x2f0: 89 59 18 mov %ebx,0x18(%rcx), cr2=0x18)",
            "s1_xen_boot_patches_verified": len(s1_hashes),
            "p1_xen_419_patches_verified": len(p1_hashes),
        }
    else:
        print("[5/5] AWS xen-syms not present on this host; standalone verification complete.")

    if args.emit_json:
        args.emit_json.parent.mkdir(parents=True, exist_ok=True)
        args.emit_json.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")

    print("LANE_05_ALL_CHECKS_PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
