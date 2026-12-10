#!/usr/bin/env python3
"""Standalone & Lab-Integrated Multi-Step PC Chain Runner — Lane 21.

Verifies multi-step grant-table & P2M page-reuse PC / RIP chains in C under
common/pc_guard.h and common/elf_cfg_check.py:
  1. Chain C3-A (3-Step #11327-01 / XSA-543 / QSB-126):
     Grantor RW grant -> mismatched RO replace_grant_p2m_mapping dropping
     PGT_writable_page while retaining p2m_grant_map_rw -> Grantor reallocates
     frame to vtable struct -> cross-domain overwrite (Class D pre-fix
     chain_xsa543_grantor_pc = 1 -> post-fix GNTST_general_error = -1,
     chain_xsa543_grantor_pc = 0).
  2. Chain C3-B (2-Step 40-MEDIUM-OPTIN PV-F2 Windows xenbus Attempt == 101
     false STATUS_SUCCESS + Windows page-reuse chain):
     1-step GnttabRevokeForeignAccess has 0 indirect calls (step1_gnttab_pc = 0),
     whereas in 2-step cross-VM page reuse, Stage 1 Attempt == 101 falsely frees
     the still-mapped physical page to the Windows pool and Stage 2 overwrites a
     reallocated Windows driver callback across the VM boundary (Class D pre-fix
     chain_pvf2_windows_pc = 1 -> post-fix STATUS_UNSUCCESSFUL 0xC0000001 +
     failed-revoke page quarantine as in xenvbd 4c4192bc/21196dd5, yielding
     chain_pvf2_windows_pc = 0, plus PV-F6 handle-0 rollback).
  3. Chain C3-C (3-Primitive Composite #11327-09 + #11327-02 + 22-MEDIUM H10-02):
     0 indirect branches across 13 xen-syms functions, PVH immunity to
     GNTTABOP_transfer (-ENOSYS = -38), self-domain get_paged_frame scope,
     32-byte numeric-only vcpu_time_info, and post-fix GNTST_bad_page (-9) /
     -EINVAL (-22) / v == current (chain_c3c_combined_pc = 0 pre & post).

All temporary outputs are written to an auto-cleaned /tmp/pc_lane21_* directory.
"""

import os
import sys

sys.dont_write_bytecode = True
os.environ["PYTHONDONTWRITEBYTECODE"] = "1"

import argparse  # noqa: E402
import hashlib  # noqa: E402
import json  # noqa: E402
from pathlib import Path  # noqa: E402
import shutil  # noqa: E402
import subprocess  # noqa: E402
import tempfile  # noqa: E402

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent

_SIBLING_COMMON = LANE_DIR.parent / "common"
_TRACKER_COMMON = Path(
    "/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"
)
COMMON_DIR = _SIBLING_COMMON if _SIBLING_COMMON.is_dir() else _TRACKER_COMMON

C_SRC = TESTS_DIR / "test_chain_grant_p2m_pvf2.c"
PC_GUARD_H = COMMON_DIR / "pc_guard.h"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"

XEN_SYMS = Path("/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms")
TCB_XEN = Path("/srv/qubes-lab/tcb/xen-4.19/xen")
PVDRIVERS_ROOT = Path("/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s7/pvdrivers")

LAB_PATCHES = {
    "11327_01_xsa543_grant_p2m": (
        Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/"
             "11327-01-xen-419-hvm-grant-replace-p2m-type.patch"),
        [
            "expected_type = (flags & GNTMAP_readonly) ? p2m_grant_map_ro",
            "if ( type != expected_type || !mfn_eq(old_mfn, frame) )",
        ],
    ),
    "11327_02_vcpu_time_area": (
        Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/"
             "11327-02-xen-419-vcpu-time-area-uaf.patch"),
        [
            "if ( v == current )",
            "force_update_vcpu_system_time(v);",
        ],
    ),
    "11327_09_gnttab_ro_ioreq": (
        Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/"
             "11327-09-xen-419-gnttab-ro-and-ioreq-write-guard.patch"),
        [
            "case -EPERM:",
            "(!readonly && (p2mt == p2m_ram_ro",
            "|| p2mt == p2m_ioreq_server",
        ],
    ),
    "h10_02_physmap_m2p_race": (
        Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/"
             "h10-02-xen-419-physmap-m2p-race.patch"),
        [
            "if ( !get_page(page, d) )",
            "set_gpfn_from_mfn(mfn_x(mfn) + i, gfn_x(gfn) + i);",
            "if ( !rc && !paging_mode_translate(e) )",
        ],
    ),
    "pv_f2_pvdrivers_xenbus": (
        Path("/srv/qubes-lab/tracker/patches/verified/saturation/s7-windows-tools-pvdrivers/"
             "pvdrivers-xenbus.patch"),
        [
            "for (Attempt = 0; Attempt < 100; Attempt++) {",
            "#define XEN_GNTTAB_INVALID_HANDLE ((ULONG)-1)",
        ],
    ),
}

LAB_ADVISORIES = [
    Path("/srv/qubes-lab/tracker/advisories/01-in-qubes-threat-model-qsb/"
         "00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md"),
    Path("/srv/qubes-lab/tracker/advisories/01-in-qubes-threat-model-qsb/"
         "00f-HIGH-xen-ring-minus-1-guest-host-panics.md"),
    Path("/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/"
         "22-MEDIUM-xen-419-guest-physmap-add-page-m2p-race.md"),
    Path("/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/"
         "40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md"),
]

MODEL_ZERO_INDIRECT_FUNCTIONS = [
    "c3a_grantor_export_rw_grant",
    "c3a_xen_create_grant_p2m_mapping",
    "c3a_xen_replace_grant_p2m_mapping",
    "c3a_grantor_try_reallocate_vtable",
    "c3a_hvm_ept_write_gfn",
    "c3b_win_xenbus_gnttab_revoke_foreign_access",
    "c3b_win_xenbus_grant_table_map_foreign_pages",
    "c3b_win_frontend_release_or_quarantine_page",
    "c3b_win_pool_alloc_driver_cb_obj",
    "c3b_linux_backend_retained_grant_write",
    "c3c_xen_get_paged_frame",
    "c3c_xen_hvm_grant_table_op_gate",
    "c3c_xen_guest_physmap_add_page_pv",
    "c3c_xen_do_vcpu_op_register_time_mem_area",
]

XEN_SYMS_ZERO_INDIRECT_FUNCTIONS = [
    "replace_grant_p2m_mapping",
    "create_grant_p2m_mapping",
    "hvm_grant_table_op",
    "do_grant_table_op",
    "map_grant_ref",
    "unmap_common.constprop.0",
    "get_paged_frame",
    "gnttab_copy",
    "gnttab_transfer",
    "guest_physmap_add_page",
    "do_vcpu_op",
    "force_update_vcpu_system_time",
    "update_secondary_system_time",
]


def run_cmd(cmd, env=None):
    if (
        cmd
        and Path(str(cmd[0])).name.startswith("clang")
        and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd)
        and "-fno-sanitize=function" not in [str(x) for x in cmd]
    ):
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


def assert_no_unknown_pc(out: str, context: str):
    require("pc_unknown=1" not in out and "PC_CONTROLLED=UNKNOWN" not in out,
            f"Unexpected unobserved/UNKNOWN pc_guard telemetry in {context}", out)
    require("msg_valid=1 pc_unknown=0" in out,
            f"Missing msg_valid=1 pc_unknown=0 telemetry in {context}", out)


def verify_c_harness(tmpdir: Path) -> dict:
    require(C_SRC.is_file(), f"Missing C harness: {C_SRC}")
    require(PC_GUARD_H.is_file(), f"Missing pc_guard.h: {PC_GUARD_H}")
    require(ELF_CFG_CHECK.is_file(), f"Missing elf_cfg_check.py: {ELF_CFG_CHECK}")

    compilers = [cc for cc in ("gcc", "clang") if shutil.which(cc)]
    require(len(compilers) == 2, f"Both gcc and clang are required, found: {compilers}")

    base_flags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror", f"-I{COMMON_DIR}"]
    san_flags = ["-fsanitize=address,undefined", "-fno-sanitize-recover=all", "-fno-omit-frame-pointer"]

    san_env = os.environ.copy()
    san_env["ASAN_OPTIONS"] = "detect_leaks=1:halt_on_error=1"
    san_env["UBSAN_OPTIONS"] = "print_stacktrace=1:halt_on_error=1"

    summary = {"compilers": compilers, "runs": [], "standalone_obj_cfg_verified": False}

    pre_tokens = (
        "[C3-A:11327-01-XSA543-3STEP] PRE-FIX mismatch_rc=0 stale_ept_rw=1 "
        "step1_2_ring_minus1_pc=0 chain_xsa543_grantor_pc=1 PC_CONTROLLED=1",
        "[C3-B:40-OPTIN-PV-F2-2STEP] PRE-FIX pinned_status=0x00000000 attempts=101 "
        "quarantined=0 cb_pfn=0x3100 spin100_status=0xc0000001 handle0_leaked=1 "
        "step1_gnttab_pc=0 chain_pvf2_windows_pc=1 PC_CONTROLLED=1",
        "[C3-C:11327-09-02-H10-02-COMPOSITE] PRE-FIX ro_write_rc=0 ioreq_write_rc=0 "
        "mmio_trap_sig=4 pvh_transfer_rc=-38 pv_m2p_corrupted=1 "
        "remote_vcpu_time_ver=5 chain_c3c_combined_pc=0 PC_CONTROLLED=0",
        "PRE_FIX_CHAINS_VERIFIED=3/3",
        "VERDICT_PRE_FIX=C3A_AND_C3B_MULTISTEP_CLASS_D_REPRODUCED__C3C_PC_CONTROLLED_0",
    )

    post_tokens = (
        "[C3-A:11327-01-XSA543-3STEP] POST-FIX mismatch_rc=-1 stale_ept_rw=0 "
        "step1_2_ring_minus1_pc=0 chain_xsa543_grantor_pc=0 PC_CONTROLLED=0",
        "[C3-B:40-OPTIN-PV-F2-2STEP] POST-FIX pinned_status=0xc0000001 attempts=100 "
        "quarantined=1 cb_pfn=0x3101 spin100_status=0x00000000 handle0_leaked=0 "
        "step1_gnttab_pc=0 chain_pvf2_windows_pc=0 PC_CONTROLLED=0",
        "[C3-C:11327-09-02-H10-02-COMPOSITE] POST-FIX ro_write_rc=-9 ioreq_write_rc=-9 "
        "mmio_eperm_rc=-9 pvh_transfer_rc=-38 physmap_stale_rc=-22 dom0_m2p=0x5 "
        "remote_vcpu_time_ver=0 chain_c3c_combined_pc=0 PC_CONTROLLED=0",
        "POST_FIX_CHAINS_VERIFIED=3/3",
        "VERDICT_POST_FIX=C3A_C3B_CLASS_D_CLOSED_AND_C3C_ZERO_PC_CONTROL_VERIFIED",
    )

    for cc in compilers:
        print(f"\n=== [C Multi-Step Chain Verification: compiler={cc}] ===")

        # 1. Pre-fix native (-O2 -g -Wall -Wextra -Werror)
        pre_bin = tmpdir / f"{cc}_pre_native"
        rc, out = run_cmd([cc, *base_flags, str(C_SRC), "-o", str(pre_bin)])
        require(rc == 0, f"{cc} pre-fix native compile failed", out)

        rc, out = run_cmd([str(pre_bin)])
        print(out.rstrip())
        require(rc == 1, f"{cc} pre-fix native expected exit 1, got {rc}", out)
        assert_no_unknown_pc(out, f"{cc}_pre_native")
        for tok in pre_tokens:
            require(tok in out, f"{cc} pre-fix native missing token: {tok}", out)
        summary["runs"].append({"name": f"{cc}_pre_native", "exit_code": rc, "status": "PASS"})

        # 2. Pre-fix ASan + UBSan (-fno-sanitize=function auto-added on clang)
        pre_san = tmpdir / f"{cc}_pre_asan_ubsan"
        rc, out = run_cmd([cc, *base_flags, *san_flags, str(C_SRC), "-o", str(pre_san)])
        require(rc == 0, f"{cc} pre-fix ASan/UBSan compile failed", out)

        rc, out = run_cmd([str(pre_san)], env=san_env)
        print(out.rstrip())
        require(rc == 1, f"{cc} pre-fix ASan/UBSan expected exit 1, got {rc}", out)
        assert_no_unknown_pc(out, f"{cc}_pre_asan_ubsan")
        require("UndefinedBehaviorSanitizer" not in out, f"{cc} pre-fix unexpected UBSan error", out)
        for tok in pre_tokens:
            require(tok in out, f"{cc} pre-fix ASan/UBSan missing token: {tok}", out)
        summary["runs"].append({"name": f"{cc}_pre_asan_ubsan", "exit_code": rc, "status": "PASS"})

        # Raw pre-fix ASan UAF probes across C3-A, C3-B, and C3-C
        for probe_flag, expected_err in (
            ("--probe-c3a-uaf", "AddressSanitizer: use-after-poison"),
            ("--probe-c3b-uaf", "AddressSanitizer: heap-use-after-free"),
            ("--probe-c3c-time-uaf", "AddressSanitizer: heap-use-after-free"),
        ):
            rc_p, out_p = run_cmd([str(pre_san), probe_flag], env=san_env)
            print(f"[{cc}_pre_asan_{probe_flag.lstrip('-')}] exit={rc_p} matched={expected_err in out_p}")
            require(rc_p != 0 and expected_err in out_p,
                    f"{cc} pre-fix ASan probe {probe_flag} did not catch {expected_err}", out_p)
            summary["runs"].append({
                "name": f"{cc}_pre_asan_{probe_flag.lstrip('-')}",
                "exit_code": rc_p,
                "status": "PASS",
            })

        # 3. Post-fix native (-DFIX_APPLIED)
        post_bin = tmpdir / f"{cc}_post_native"
        rc, out = run_cmd([cc, *base_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_bin)])
        require(rc == 0, f"{cc} post-fix native compile failed", out)

        rc, out = run_cmd([str(post_bin)])
        print(out.rstrip())
        require(rc == 0, f"{cc} post-fix native expected exit 0, got {rc}", out)
        assert_no_unknown_pc(out, f"{cc}_post_native")
        for tok in post_tokens:
            require(tok in out, f"{cc} post-fix native missing token: {tok}", out)
        summary["runs"].append({"name": f"{cc}_post_native", "exit_code": rc, "status": "PASS"})

        # 4. Post-fix ASan + UBSan + LSan (-DFIX_APPLIED)
        post_san = tmpdir / f"{cc}_post_asan_ubsan"
        rc, out = run_cmd([cc, *base_flags, *san_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_san)])
        require(rc == 0, f"{cc} post-fix ASan/UBSan compile failed", out)

        rc, out = run_cmd([str(post_san)], env=san_env)
        print(out.rstrip())
        require(rc == 0, f"{cc} post-fix ASan/UBSan expected exit 0, got {rc}", out)
        assert_no_unknown_pc(out, f"{cc}_post_asan_ubsan")
        require(
            "AddressSanitizer" not in out
            and "UndefinedBehaviorSanitizer" not in out
            and "LeakSanitizer" not in out,
            f"{cc} unexpected sanitizer error in post-fix build",
            out,
        )
        for tok in post_tokens:
            require(tok in out, f"{cc} post-fix ASan/UBSan missing token: {tok}", out)

        for probe_flag in ("--probe-c3a-uaf", "--probe-c3b-uaf", "--probe-c3c-time-uaf"):
            rc_p, out_p = run_cmd([str(post_san), probe_flag], env=san_env)
            require(rc_p == 0 and "Sanitizer" not in out_p,
                    f"{cc} post-fix ASan probe {probe_flag} failed", out_p)
        summary["runs"].append({"name": f"{cc}_post_asan_ubsan_lsan", "exit_code": rc, "status": "PASS"})

    # 5. Standalone ELF CFG verification on compiled .o objects (pre-fix & post-fix)
    fn_args = []
    for fn in MODEL_ZERO_INDIRECT_FUNCTIONS:
        fn_args.extend(["--fn", fn])

    for mode_tag, extra_defs in (("pre", []), ("post", ["-DFIX_APPLIED"])):
        obj_file = tmpdir / f"lane21_{mode_tag}_noinline.o"
        rc, out = run_cmd([
            compilers[0], "-O2", "-fno-inline", "-g", "-Wall", "-Wextra", "-Werror",
            f"-I{COMMON_DIR}", *extra_defs, "-c", str(C_SRC), "-o", str(obj_file),
        ])
        require(rc == 0, f"Object compile for standalone {mode_tag} CFG check failed", out)

        rc, out = run_cmd([
            sys.executable, "-B", str(ELF_CFG_CHECK), str(obj_file),
            *fn_args, "--assert-zero-indirect-calls",
        ])
        print(f"\n=== [Standalone Object Static CFG Check ({mode_tag}-fix Boundary Functions)] ===")
        print(out.rstrip())
        require(rc == 0, f"Standalone {mode_tag}-fix boundary functions had unexpected indirect calls", out)

        rc_j, out_j = run_cmd([sys.executable, "-B", str(ELF_CFG_CHECK), str(obj_file), *fn_args, "--json"])
        require(rc_j == 0, "JSON CFG check failed", out_j)
        jdata = json.loads(out_j)
        matched_bases = {k.split(".")[0] for k in jdata["functions"]}
        require(matched_bases == set(MODEL_ZERO_INDIRECT_FUNCTIONS),
                f"Expected base functions {MODEL_ZERO_INDIRECT_FUNCTIONS}, found {sorted(matched_bases)}")
        for fn_name, fn_rec in jdata["functions"].items():
            require(len(fn_rec["dynamic_indirect_jmps"]) == 0,
                    f"Unexpected dynamic indirect jmp in {fn_name}: {fn_rec}")

    # Positive-control CFG check: victim callback dispatchers must each have 1 indirect branch
    obj_post = tmpdir / "lane21_post_noinline.o"
    rc_pos, out_pos = run_cmd([
        sys.executable, "-B", str(ELF_CFG_CHECK), str(obj_post),
        "--fn", "dispatch_grantor_reallocated_vtable",
        "--fn", "dispatch_windows_reallocated_driver_cb",
        "--json",
    ])
    require(rc_pos == 0, "Positive-control victim dispatcher CFG check failed", out_pos)
    pos_fns = json.loads(out_pos)["functions"]
    for vname in ("dispatch_grantor_reallocated_vtable", "dispatch_windows_reallocated_driver_cb"):
        vrec = pos_fns[vname]
        ind_total = len(vrec["dynamic_indirect_calls"]) + len(vrec["dynamic_indirect_jmps"])
        require(ind_total == 1, f"Expected 1 indirect branch in {vname}, got {vrec}")
    print("[Harness CFG Separation Verified] 14/14 hypervisor & grant-table functions have "
          "0 indirect branches; both victim reallocated-page callback dispatchers have 1 each.")
    summary["standalone_obj_cfg_verified"] = True
    return summary


def verify_lab_artifacts(require_lab: bool = False) -> dict:
    if not XEN_SYMS.is_file():
        if require_lab:
            raise FileNotFoundError(f"--require-lab specified, but missing xen-syms: {XEN_SYMS}")
        print("\n[SKIP] AWS lab xen-syms / TCB / tracker cross-check (standalone clean-clone mode)")
        return {"present": False, "skipped": True, "mode": "standalone_clean_clone"}

    print("\n=== [Lab Cross-Check 1/3: xen-syms Static ELF CFG & Disassembly Invariants] ===")
    xen_syms_sha256 = hashlib.sha256(XEN_SYMS.read_bytes()).hexdigest()

    fn_args = []
    for fn in XEN_SYMS_ZERO_INDIRECT_FUNCTIONS:
        fn_args.extend(["--fn", fn])

    rc, out = run_cmd([
        sys.executable, "-B", str(ELF_CFG_CHECK), str(XEN_SYMS),
        *fn_args, "--assert-zero-indirect-calls",
    ])
    print(out.rstrip())
    require(rc == 0, "elf_cfg_check.py failed on xen-syms", out)

    rc_j, out_j = run_cmd([sys.executable, "-B", str(ELF_CFG_CHECK), str(XEN_SYMS), *fn_args, "--json"])
    require(rc_j == 0, "elf_cfg_check.py --json failed on xen-syms", out_j)
    cfg_data = json.loads(out_j)
    require(cfg_data["functions_found"] >= len(XEN_SYMS_ZERO_INDIRECT_FUNCTIONS),
            f"Expected >= {len(XEN_SYMS_ZERO_INDIRECT_FUNCTIONS)} symbols in xen-syms, got {cfg_data['functions_found']}")
    for fn_name, fn_rec in cfg_data["functions"].items():
        require(len(fn_rec["dynamic_indirect_jmps"]) == 0,
                f"Unexpected dynamic indirect jump in xen-syms {fn_name}: {fn_rec}")

    # 1. replace_grant_p2m_mapping (C3-A: XSA-543 expected_type 7/8 check)
    rgnt_addr = int(cfg_data["functions"]["replace_grant_p2m_mapping"]["address"], 16)
    rc_d1, dis_rgnt = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(rgnt_addr)}",
        f"--stop-address={hex(rgnt_addr + 0x100)}",
    ])
    require(rc_d1 == 0 and "$0x7,%r13d" in dis_rgnt and "<p2m_remove_page>" in dis_rgnt,
            "replace_grant_p2m_mapping disassembly missing XSA-543 expected_type check", dis_rgnt)

    # 2. get_paged_frame (C3-C: 11327-09 p2m_ram_ro=3 / p2m_ioreq_server=15 -> -9)
    gpf_addr = int(cfg_data["functions"]["get_paged_frame"]["address"], 16)
    rc_d2, dis_gpf = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(gpf_addr)}",
        f"--stop-address={hex(gpf_addr + 0xa0)}",
    ])
    require(rc_d2 == 0 and "$0x3,%edx" in dis_gpf and "$0xf,%edx" in dis_gpf and "$0xfffffff7,%eax" in dis_gpf,
            "get_paged_frame disassembly missing 11327-09 RO/ioreq -> GNTST_bad_page (-9)", dis_gpf)

    # 3. hvm_grant_table_op (C3-C: PVH/HVM allowlist bitmask 0x0d67 -> -ENOSYS = -38 on GNTTABOP_transfer)
    hgop_addr = int(cfg_data["functions"]["hvm_grant_table_op"]["address"], 16)
    rc_d3, dis_hgop = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(hgop_addr)}",
        f"--stop-address={hex(hgop_addr + 0x50)}",
    ])
    require(rc_d3 == 0 and "$0xd67,%eax" in dis_hgop and "$0xffffffffffffffda,%rax" in dis_hgop,
            "hvm_grant_table_op disassembly missing 0x0d67 bitmask / -ENOSYS (-38)", dis_hgop)

    # 4. guest_physmap_add_page (C3-C: h10-02 get_page held across set_gpfn_from_mfn -> -EINVAL = -22)
    gpap_addr = int(cfg_data["functions"]["guest_physmap_add_page"]["address"], 16)
    rc_d4, dis_gpap = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(gpap_addr)}",
        f"--stop-address={hex(gpap_addr + 0x120)}",
    ])
    require(
        rc_d4 == 0
        and "<get_page>" in dis_gpap
        and "<set_gpfn_from_mfn>" in dis_gpap
        and "<put_page>" in dis_gpap
        and "$0xffffffea,%eax" in dis_gpap,
        "guest_physmap_add_page disassembly missing get_page/set_gpfn_from_mfn/put_page/-EINVAL",
        dis_gpap,
    )

    # 5. update_secondary_system_time (C3-C: 11327-02 32-byte numeric vcpu_time_info stores)
    ust_addr = int(cfg_data["functions"]["update_secondary_system_time"]["address"], 16)
    rc_d5, dis_ust = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(ust_addr + 0x100)}",
        f"--stop-address={hex(ust_addr + 0x140)}",
    ])
    require(
        rc_d5 == 0
        and "0x8(%rax)" in dis_ust
        and "0x10(%rax)" in dis_ust
        and "0x18(%rax)" in dis_ust
        and "$0x1,%edx" in dis_ust,
        "update_secondary_system_time disassembly missing 32-byte numeric timestamp stores",
        dis_ust,
    )
    print("[xen-syms objdump] Verified replace_grant_p2m_mapping, get_paged_frame, "
          "hvm_grant_table_op, guest_physmap_add_page, and update_secondary_system_time.")

    print("\n=== [Lab Cross-Check 2/3: Xen 4.19 & Windows PV-Driver Primary-Source Audit] ===")
    hvm_gnt_c = TCB_XEN / "arch/x86/hvm/grant_table.c"
    com_gnt_c = TCB_XEN / "common/grant_table.c"
    physmap_c = TCB_XEN / "arch/x86/mm/physmap.c"
    domain_c = TCB_XEN / "arch/x86/domain.c"
    time_c = TCB_XEN / "arch/x86/time.c"
    xenbus_gnt_c = PVDRIVERS_ROOT / "xenbus/src/xenbus/gnttab.c"
    xenvbd_grn_c = PVDRIVERS_ROOT / "xenvbd/src/xenvbd/granter.c"

    for src_p in (hvm_gnt_c, com_gnt_c, physmap_c, domain_c, time_c, xenbus_gnt_c, xenvbd_grn_c):
        require(src_p.is_file(), f"Missing primary source file: {src_p}")

    require("expected_type = (flags & GNTMAP_readonly)" in hvm_gnt_c.read_text(errors="replace"),
            "TCB hvm/grant_table.c missing XSA-543 expected_type check")
    require("p2mt == p2m_ioreq_server" in com_gnt_c.read_text(errors="replace"),
            "TCB common/grant_table.c missing 11327-09 p2m_ioreq_server guard")
    require("if ( !get_page(page, d) )" in physmap_c.read_text(errors="replace"),
            "TCB arch/x86/mm/physmap.c missing h10-02 get_page guard")
    require("if ( v == current )" in domain_c.read_text(errors="replace"),
            "TCB arch/x86/domain.c missing 11327-02 v == current guard")
    require("while (Attempt++ < 100)" in xenbus_gnt_c.read_text(errors="replace"),
            "Pinned xenbus gnttab.c missing unpatched while (Attempt++ < 100) baseline")
    require("ASSERT(NT_SUCCESS(status));" in xenvbd_grn_c.read_text(errors="replace"),
            "Pinned xenvbd granter.c missing debug-only ASSERT(NT_SUCCESS(status)) baseline")
    print("[Primary Source Audit] Verified Xen 4.19 grant/physmap/time TCB sources and "
          "pinned Windows xenbus/xenvbd PV-driver grant-revocation baselines.")

    print("\n=== [Lab Cross-Check 3/3: Verified Patches & Advisories SHA-256 Audit] ===")
    patch_hashes = {}
    for key, (ppath, snippets) in LAB_PATCHES.items():
        require(ppath.is_file(), f"Missing verified patch ({key}): {ppath}")
        raw = ppath.read_bytes()
        sha = hashlib.sha256(raw).hexdigest()
        txt = raw.decode("utf-8", errors="replace")
        for snip in snippets:
            require(snip in txt, f"Patch {key} ({ppath}) missing expected snippet: {snip}")
        patch_hashes[key] = {"path": str(ppath), "sha256": sha}

    for adv in LAB_ADVISORIES:
        require(adv.is_file(), f"Missing advisory: {adv}")

    print(f"[Verified Patches Audit] All {len(patch_hashes)} verified patches & "
          f"{len(LAB_ADVISORIES)} advisories verified.")

    return {
        "present": True,
        "xen_syms": str(XEN_SYMS),
        "xen_syms_sha256": xen_syms_sha256,
        "xen_syms_zero_indirect_functions_matched": cfg_data["functions_found"],
        "verified_patches": patch_hashes,
    }


def main() -> int:
    ap = argparse.ArgumentParser(
        description="Lane 21 Multi-Step Grant-Table & P2M Page-Reuse PC Chain Runner"
    )
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require AWS lab /srv/qubes-lab xen-syms, TCB sources, and verified patches",
    )
    args = ap.parse_args()

    tmpdir = Path(tempfile.mkdtemp(prefix=f"pc_lane21_{os.getpid()}_", dir="/tmp"))
    try:
        c_res = verify_c_harness(tmpdir)
        lab_res = verify_lab_artifacts(require_lab=args.require_lab)
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)

    require(not tmpdir.exists(), f"Temp directory was not cleaned up: {tmpdir}")
    leftover = [
        p.name for p in TESTS_DIR.iterdir()
        if p.name == "__pycache__" or p.suffix in (".o", ".out", ".so", ".pyc")
    ]
    require(not leftover, f"Unexpected build/cache artifacts in {TESTS_DIR}: {leftover}")

    print("\n=== LANE-21 (MULTI-STEP GRANT-TABLE & P2M PAGE-REUSE PC CHAINS) ALL CHECKS PASSED ===")
    print(json.dumps({
        "c_harness": c_res,
        "lab_cross_check": {k: v for k, v in lab_res.items() if k != "verified_patches"},
        "verified_patches_count": len(lab_res.get("verified_patches", {})),
    }, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
