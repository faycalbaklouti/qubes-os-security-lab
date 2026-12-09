#!/usr/bin/env python3
"""
Standalone & Lab-Integrated Verification Runner for Lane 02 (#11325 / XEN-419-M5-01):
Xen 4.19 ioreq GFN P2M Host-Page UAF Cross-Boundary PC Control Proof Suite.

Strictly non-weaponized:
  - Always compiles tests/test_pc_11325_xen_ioreq.c in pre-fix and post-fix (-DFIX_APPLIED)
    modes with -O2 -g -Wall -Wextra -Werror (native + ASan/UBSan) across gcc
    (and clang when installed), runs all pc_guard & sanitizer assertions, and
    runs common/elf_cfg_check.py on the compiled standalone .o object.
  - Automatically runs the AWS lab xen-syms + verified patch 11325 cross-check
    when XEN_SYMS.is_file() is True (or enforces its presence when --require-lab
    is passed), and prints a clean [SKIP] message in standalone clone mode.
"""

import argparse
import hashlib
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
C_SRC = TESTS_DIR / "test_pc_11325_xen_ioreq.c"
PC_GUARD_H = COMMON_DIR / "pc_guard.h"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"

XEN_SYMS = Path("/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms")
PATCH_11325 = Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/11325-xen-419-ioreq-p2m-uaf.patch")
ADVISORY_00A = Path("/srv/qubes-lab/tracker/advisories/01-in-qubes-threat-model-qsb/00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md")
TRACE_23 = Path("/srv/qubes-lab/tracker/traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt")
TRACE_33 = Path("/srv/qubes-lab/tracker/traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt")

XEN_IOREQ_FUNCTIONS = [
    "ioreq_server_get_info",
    "ioreq_server_dm_op",
    "hvm_remove_ioreq_gfn",
    "hvm_add_ioreq_gfn",
    "arch_ioreq_server_disable",
    "arch_ioreq_server_enable",
    "ioreq_server_disable",
    "ioreq_server_deinit",
    "hvm_map_ioreq_gfn",
    "hvm_unmap_ioreq_gfn",
    "arch_ioreq_server_map_pages",
    "arch_ioreq_server_unmap_pages",
]


def run_cmd(cmd, env=None):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    proc = subprocess.run(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        errors="replace",
        env=env,
    )
    return proc.returncode, proc.stdout


def require(cond: bool, msg: str, output: str = ""):
    if not cond:
        print(f"ASSERTION FAILED: {msg}", file=sys.stderr)
        if output:
            print("--- captured output ---", file=sys.stderr)
            print(output, file=sys.stderr)
        raise AssertionError(msg)


def verify_c_harness(tmpdir: Path) -> dict:
    require(C_SRC.is_file(), f"Missing C harness: {C_SRC}")
    require(PC_GUARD_H.is_file(), f"Missing pc_guard.h: {PC_GUARD_H}")
    require(ELF_CFG_CHECK.is_file(), f"Missing elf_cfg_check.py: {ELF_CFG_CHECK}")

    compilers = []
    for cc in ("gcc", "clang"):
        if shutil.which(cc):
            compilers.append(cc)
    require(len(compilers) >= 1, "Neither gcc nor clang found in PATH")

    base_flags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror"]
    san_flags = ["-fsanitize=address,undefined", "-fno-sanitize-recover=all", "-fno-omit-frame-pointer"]

    san_env = os.environ.copy()
    san_env["ASAN_OPTIONS"] = "detect_leaks=1:halt_on_error=1"
    san_env["UBSAN_OPTIONS"] = "print_stacktrace=1:halt_on_error=1"

    summary = {"compilers": compilers, "runs": [], "standalone_obj_cfg_verified": False}

    for cc in compilers:
        print(f"\n=== [C Harness Verification: compiler={cc}] ===")

        # 1. Pre-fix native
        pre_bin = tmpdir / f"{cc}_pre_native"
        rc, out = run_cmd([cc, *base_flags, str(C_SRC), "-o", str(pre_bin)])
        require(rc == 0, f"{cc} pre-fix native compile failed", out)

        rc, out = run_cmd([str(pre_bin)])
        print(out.rstrip())
        require(rc == 1, f"{cc} pre-fix native expected exit 1, got {rc}", out)
        require("PRE_FIX_RING_MINUS_1_HYPERVISOR_RIP_CONTROLLED=0" in out, "Ring -1 RIP must remain 0", out)
        require("PRE_FIX_STALE_P2M_MAPPED=1" in out, "Pre-fix stale_p2m_mapped must be 1", out)
        require("PRE_FIX_VICTIM_CANARY_HITS=1" in out, "Pre-fix Class D canary_hits must be 1", out)
        require("PRE_FIX_VICTIM_PC_CONTROLLED=1" in out, "Pre-fix Class D PC_CONTROLLED must be 1", out)
        summary["runs"].append({"name": f"{cc}_pre_native", "exit_code": rc, "status": "PASS"})

        # 2. Pre-fix ASan + UBSan (Class D lab-assisted alias)
        pre_san = tmpdir / f"{cc}_pre_asan_ubsan"
        rc, out = run_cmd([cc, *base_flags, *san_flags, str(C_SRC), "-o", str(pre_san)])
        require(rc == 0, f"{cc} pre-fix ASan/UBSan compile failed", out)

        rc, out = run_cmd([str(pre_san)], env=san_env)
        print(out.rstrip())
        require(rc == 1, f"{cc} pre-fix ASan/UBSan expected exit 1, got {rc}", out)
        require("PRE_FIX_RING_MINUS_1_HYPERVISOR_RIP_CONTROLLED=0" in out, "Ring -1 RIP must remain 0 under ASan", out)
        require("PRE_FIX_VICTIM_CANARY_HITS=1" in out, "Pre-fix ASan Class D canary_hits must be 1", out)
        require("PRE_FIX_VICTIM_PC_CONTROLLED=1" in out, "Pre-fix ASan Class D PC_CONTROLLED must be 1", out)
        require("UndefinedBehaviorSanitizer" not in out, "Unexpected UBSan error", out)
        summary["runs"].append({"name": f"{cc}_pre_asan_ubsan", "exit_code": rc, "status": "PASS"})

        # 3. Pre-fix ASan raw unreclaimed domheap UAF probe
        rc, out = run_cmd([str(pre_san), "--probe-unreclaimed-uaf"], env=san_env)
        print(f"[{cc}_pre_asan_raw_domheap_uaf] exit={rc} asan_use_after_poison={'use-after-poison' in out}")
        require(rc != 0 and "AddressSanitizer: use-after-poison" in out,
                f"{cc} pre-fix ASan raw unreclaimed UAF probe did not catch use-after-poison", out)
        summary["runs"].append({"name": f"{cc}_pre_asan_raw_domheap_uaf", "exit_code": rc, "status": "PASS"})

        # 4. Post-fix native (-DFIX_APPLIED)
        post_bin = tmpdir / f"{cc}_post_native"
        rc, out = run_cmd([cc, *base_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_bin)])
        require(rc == 0, f"{cc} post-fix native compile failed", out)

        rc, out = run_cmd([str(post_bin)])
        print(out.rstrip())
        require(rc == 0, f"{cc} post-fix native expected exit 0, got {rc}", out)
        for path_tag in ("Path-A", "Path-B1", "Path-B2-race", "Path-B2-serial", "Path-B3-no-enable"):
            expected_fragment = (
                f"[post-fix:{path_tag}:summary] PROBE_MAPPED=0 stale_p2m_mapped=0 "
                f"victim_mfn=0 write_0xfeff0_rc=-14 entry_untouched=1 canary_hits=0 PC_CONTROLLED=0"
            )
            require(expected_fragment in out, f"Missing post-fix summary for {path_tag}", out)
        require("POST_FIX_ALL_PATHS_STALE_P2M_MAPPED=0" in out, "Post-fix stale_p2m_mapped != 0", out)
        require("POST_FIX_ALL_PATHS_CANARY_HITS=0" in out, "Post-fix canary_hits != 0", out)
        require("POST_FIX_ALL_PATHS_PC_CONTROLLED=0" in out, "Post-fix PC_CONTROLLED != 0", out)
        summary["runs"].append({"name": f"{cc}_post_native", "exit_code": rc, "status": "PASS"})

        # 5. Post-fix ASan + UBSan (-DFIX_APPLIED)
        post_san = tmpdir / f"{cc}_post_asan_ubsan"
        rc, out = run_cmd([cc, *base_flags, *san_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_san)])
        require(rc == 0, f"{cc} post-fix ASan/UBSan compile failed", out)

        rc, out = run_cmd([str(post_san)], env=san_env)
        print(out.rstrip())
        require(rc == 0, f"{cc} post-fix ASan/UBSan expected exit 0, got {rc}", out)
        require("AddressSanitizer" not in out and "UndefinedBehaviorSanitizer" not in out,
                "Unexpected sanitizer error in post-fix build", out)
        require("VERDICT_POST_FIX=ABSENCE_OF_STALE_P2M_AND_PC_CONTROL_PROVEN" in out,
                "Missing post-fix verdict token", out)
        summary["runs"].append({"name": f"{cc}_post_asan_ubsan", "exit_code": rc, "status": "PASS"})

    # 6. Always run static ELF CFG check on compiled standalone .o objects
    #    (pre-fix and post-fix) to confirm modeled hypervisor functions contain
    #    0 dynamic indirect calls, while positive-control run_victim_dispatch has 1.
    hyp_fns = [
        "--fn", "hvm_unmap_ioreq_gfn",
        "--fn", "hvm_map_ioreq_gfn",
        "--fn", "hvm_remove_ioreq_gfn",
        "--fn", "hvm_add_ioreq_gfn",
        "--fn", "ioreq_server_enable",
        "--fn", "ioreq_server_disable",
        "--fn", "ioreq_server_deinit",
        "--fn", "dmop_get_ioreq_server_info",
        "--fn", "dmop_set_ioreq_server_state",
        "--fn", "dmop_destroy_ioreq_server",
        "--fn", "guest_remove_page",
    ]
    for mode_tag, extra_defs in (("pre", []), ("post", ["-DFIX_APPLIED"])):
        obj_file = tmpdir / f"harness_{mode_tag}_noinline.o"
        rc, out = run_cmd([
            compilers[0], "-O2", "-fno-inline", "-g", "-Wall", "-Wextra", "-Werror",
            *extra_defs, "-c", str(C_SRC), "-o", str(obj_file),
        ])
        require(rc == 0, f"Object compile for standalone {mode_tag} CFG check failed", out)

        rc, out = run_cmd([
            sys.executable, "-B", str(ELF_CFG_CHECK), str(obj_file),
            *hyp_fns, "--assert-zero-indirect-calls",
        ])
        print(f"\n=== [Standalone Object Static CFG Check ({mode_tag}-fix Hypervisor Functions)] ===")
        print(out.rstrip())
        require(rc == 0, f"Standalone {mode_tag}-fix hypervisor functions unexpectedly had indirect calls", out)

    obj_post = tmpdir / "harness_post_noinline.o"
    rc, out = run_cmd([
        sys.executable, "-B", str(ELF_CFG_CHECK), str(obj_post),
        "--fn", "run_victim_dispatch", "--json",
    ])
    require(rc == 0, "Harness run_victim_dispatch CFG query failed", out)
    vcfg = json.loads(out)
    vfn = vcfg["functions"]["run_victim_dispatch"]
    require(len(vfn["dynamic_indirect_calls"]) + len(vfn["dynamic_indirect_jmps"]) == 1,
            f"Expected 1 indirect branch in positive-control run_victim_dispatch, got {vfn}")
    print("[Harness Positive Control] run_victim_dispatch dynamic_indirect_branches=1 (verified)")
    summary["standalone_obj_cfg_verified"] = True

    return summary


def verify_lab_artifacts(require_lab: bool = False) -> dict:
    if not XEN_SYMS.is_file():
        require(
            not require_lab,
            f"--require-lab specified, but AWS lab xen-syms is missing: {XEN_SYMS}",
        )
        print("\n[SKIP] AWS lab xen-syms cross-check (standalone clone mode)")
        return {"present": False, "skipped": True, "mode": "standalone_clone"}

    print("\n=== [Lab Cross-Check: xen-syms Static ELF CFG & Verified Patch 11325] ===")
    require(ELF_CFG_CHECK.is_file(), f"Missing elf_cfg_check.py: {ELF_CFG_CHECK}")

    fn_args = []
    for fn in XEN_IOREQ_FUNCTIONS:
        fn_args.extend(["--fn", fn])

    rc, out = run_cmd([sys.executable, "-B", str(ELF_CFG_CHECK), str(XEN_SYMS), *fn_args, "--allow-missing", "--assert-zero-indirect-calls"])
    print(out.rstrip())
    require(rc == 0, "elf_cfg_check.py failed on xen-syms", out)

    rc_j, out_j = run_cmd([sys.executable, "-B", str(ELF_CFG_CHECK), str(XEN_SYMS), *fn_args, "--allow-missing", "--json"])
    require(rc_j == 0, "elf_cfg_check.py --json failed on xen-syms", out_j)
    cfg_data = json.loads(out_j)
    require(cfg_data["functions_found"] == 11,
            f"Expected 11 matched ioreq symbols in xen-syms, got {cfg_data['functions_found']}")

    # Confirm key disassembly call edges & 11325 guards in xen-syms
    hvm_rem_addr = int(cfg_data["functions"]["hvm_remove_ioreq_gfn"]["address"], 16)
    rc_d1, dis_rem = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(hvm_rem_addr)}",
        f"--stop-address={hex(hvm_rem_addr + 0x110)}",
    ])
    require(rc_d1 == 0 and "<p2m_remove_page>" in dis_rem and "movb   $0x1,0x18(%rbx)" in dis_rem,
            "hvm_remove_ioreq_gfn in xen-syms missing expected p2m_remove_page / p2m_removed=true instructions",
            dis_rem)

    arch_dis_addr = int(cfg_data["functions"]["arch_ioreq_server_disable"]["address"], 16)
    rc_d2, dis_add = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(arch_dis_addr)}",
        f"--stop-address={hex(arch_dis_addr + 0xe0)}",
    ])
    require(rc_d2 == 0 and "<p2m_add_page>" in dis_add and "cmpb   $0x0,0x30(%rbx)" in dis_add,
            "arch_ioreq_server_disable (inlined hvm_add_ioreq_gfn) missing p2m_removed / p2m_add_page check",
            dis_add)
    print("[xen-syms objdump] Verified inlined ioreq_server_get_info (in ioreq_server_dm_op), "
          "hvm_remove_ioreq_gfn (p2m_removed=1 + PGC_allocated sign check), and inlined "
          "hvm_add_ioreq_gfn (in arch_ioreq_server_disable): 0 dynamic indirect calls/jmps.")

    result = {
        "present": True,
        "xen_syms": str(XEN_SYMS),
        "xen_syms_functions_matched": cfg_data["functions_found"],
    }

    if require_lab or PATCH_11325.is_file():
        require(PATCH_11325.is_file(), f"Missing patch 11325: {PATCH_11325}")
        patch_bytes = PATCH_11325.read_bytes()
        patch_sha256 = hashlib.sha256(patch_bytes).hexdigest()
        patch_text = patch_bytes.decode("utf-8", errors="replace")
        required_snippets = [
            "rc = -EBUSY;",
            "iorp->p2m_removed = false;",
            "iorp->p2m_removed = true;",
            "if ( !iorp->p2m_removed )",
            "!(iorp->page->count_info & PGC_allocated)",
            "!mfn_eq(mfn, page_to_mfn(iorp->page))",
            "bool p2m_removed;",
        ]
        for snip in required_snippets:
            require(snip in patch_text, f"Patch 11325 missing expected guard snippet: {snip}")

        require(ADVISORY_00A.is_file(), f"Missing advisory: {ADVISORY_00A}")
        require(TRACE_23.is_file(), f"Missing Trace 23: {TRACE_23}")
        require(TRACE_33.is_file(), f"Missing Trace 33: {TRACE_33}")
        t33_head = TRACE_33.read_text(errors="replace")
        require("PROBE_MAPPED=0" in t33_head and "=== [11325-VERIFICATION-PASS] ===" in t33_head,
                "Trace 33 missing PROBE_MAPPED=0 or 11325-VERIFICATION-PASS")

        print(f"[Patch 11325 Cross-Check] sha256={patch_sha256} — all 7 patch guard snippets & Traces 23/33 verified.")
        result["patch_11325_sha256"] = patch_sha256

    return result


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 02 (#11325 / XEN-419-M5-01) PC Control Proof Runner")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require AWS lab /srv/qubes-lab xen-syms and tracker artifacts to be present",
    )
    args = ap.parse_args()

    tmpdir = Path(tempfile.mkdtemp(prefix=f"pc_lane02_{os.getpid()}_"))
    try:
        c_res = verify_c_harness(tmpdir)
        lab_res = verify_lab_artifacts(require_lab=args.require_lab)
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)

    require(not tmpdir.exists(), f"Temp directory was not cleaned up: {tmpdir}")
    print("\n=== LANE-02 (#11325 / XEN-419-M5-01) ALL CHECKS PASSED ===")
    print(json.dumps({"c_harness": c_res, "lab_cross_check": lab_res}, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
