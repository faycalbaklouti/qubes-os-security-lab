#!/usr/bin/env python3
"""
Standalone & Lab-Integrated Verification Runner for Lane 17e (M6 & M12):
  - M6: Hardware DMA / VT-d & AMD-Vi IOMMU / EPT / Grant-Table Code-Page
        Overwrite Isolation (48-MEDIUM p2-linux-618/0001..0003 usbip, #11327-01
        XSA-543/QSB-126, #11327-09 gnttab RO/ioreq, PV-F2 pvdrivers-xenbus,
        #11325 ioreq EPT+IOMMU P2M).
  - M12: Xen 4.19 Ring -1 x86_emulate Control-Flow vs W^X Instruction-Stub
         Isolation (+ #11327-06 / s1-0006 lazy-FPU get_fpu), #11327-05
         pv_emulate_sw_interrupt, and 37-MEDIUM (s1-0002) VMX vpid=0 INVEPT &
         VPID 0000H Host-TLB / HOST_RIP Invariance.

Strictly non-weaponized:
  - Compiles tests/test_pc_obscure_dma_xen_emul.c only into an auto-cleaned
    /tmp/pc_lane17e_* directory (zero ELF/.o/__pycache__ in tests/).
  - Tests both GCC and Clang with -O2 -g -Wall -Wextra -Werror (native +
    ASan/UBSan/LSan) across pre-fix and post-fix (-DFIX_APPLIED) modes, plus
    common/elf_cfg_check.py on compiled .o objects.
  - Supports --require-lab (full xen-syms, TCB source, and verified-patch
    audit) AND clean-clone standalone mode (e.g. unshare -m with tmpfs over
    /srv/qubes-lab).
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

sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = LANE_DIR.parent / "common"
C_SRC = TESTS_DIR / "test_pc_obscure_dma_xen_emul.c"
PC_GUARD_H = COMMON_DIR / "pc_guard.h"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"

XEN_SYMS = Path("/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms")
TCB_XEN = Path("/srv/qubes-lab/tcb/xen-4.19/xen")
TCB_LINUX = Path("/srv/qubes-lab/tcb/linux-6.18")

LAB_PATCHES = {
    "p2_0001_usbip_dma_flags": (
        Path("/srv/qubes-lab/tracker/patches/verified/post-saturation/p2-linux-618/"
             "0001-usbip-never-take-URB_NO_TRANSFER_DMA_MAP-or-URB_FREE.patch"),
        ["~(URB_NO_TRANSFER_DMA_MAP | URB_FREE_BUFFER)", "allowed = (URB_NO_INTERRUPT | URB_DIR_MASK);"],
    ),
    "p2_0002_usbip_num_urbs_uaf": (
        Path("/srv/qubes-lab/tracker/patches/verified/post-saturation/p2-linux-618/"
             "0002-usbip-stub_rx-do-not-read-stub_priv-after-the-last-U.patch"),
        ["for (i = 0; i < num_urbs; i++) {"],
    ),
    "p2_0003_usbip_ctrl_iso_sg": (
        Path("/srv/qubes-lab/tracker/patches/verified/post-saturation/p2-linux-618/"
             "0003-usbip-stub_rx-reject-negative-lengths-and-scatterlis.patch"),
        ["pdu->u.cmd_submit.transfer_buffer_length < 0", "(use_sg && !usb_pipebulk(pipe) && !usb_pipeint(pipe))"],
    ),
    "11327_01_xsa543_grant_p2m": (
        Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/"
             "11327-01-xen-419-hvm-grant-replace-p2m-type.patch"),
        ["expected_type = (flags & GNTMAP_readonly) ? p2m_grant_map_ro", "if ( type != expected_type || !mfn_eq(old_mfn, frame) )"],
    ),
    "11327_05_pv_sw_int_addr_size": (
        Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/"
             "11327-05-xen-419-pv-sw-interrupt-addr-size.patch"),
        ["ctxt.ctxt.cpu_policy = currd->arch.cpu_policy;", "ctxt.ctxt.addr_size = ar & _SEGMENT_L ? 64 : ar & _SEGMENT_DB ? 32 : 16;"],
    ),
    "11327_06_vcvtps2ph_get_fpu": (
        Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/"
             "11327-06-xen-419-x86-emul-vcvtps2ph-get-fpu.patch"),
        ["get_fpu("],
    ),
    "11327_09_gnttab_ro_ioreq": (
        Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/"
             "11327-09-xen-419-gnttab-ro-and-ioreq-write-guard.patch"),
        ["case -EPERM:", "(!readonly && (p2mt == p2m_ram_ro", "|| p2mt == p2m_ioreq_server"],
    ),
    "pv_f2_pvdrivers_xenbus": (
        Path("/srv/qubes-lab/tracker/patches/verified/saturation/s7-windows-tools-pvdrivers/"
             "pvdrivers-xenbus.patch"),
        ["for (Attempt = 0; Attempt < 100; Attempt++) {", "#define XEN_GNTTAB_INVALID_HANDLE ((ULONG)-1)"],
    ),
    "11325_ioreq_ept_iommu_p2m": (
        Path("/srv/qubes-lab/tracker/patches/verified/xen-qemu/"
             "11325-xen-419-ioreq-p2m-uaf.patch"),
        ["rc = -EBUSY;", "iorp->p2m_removed = true;", "if ( !iorp->p2m_removed )", "!(iorp->page->count_info & PGC_allocated)"],
    ),
    "s1_0002_vmx_vpid0_invept": (
        Path("/srv/qubes-lab/tracker/patches/verified/saturation/s1-xen-boot/"
             "0002-x86-vmx-do-not-skip-INVEPT-in-vmx_vmenter_helper-whe.patch"),
        ["if ( cpu_has_vmx_vpid )", "vpid_sync_all();"],
    ),
    "s1_0006_femms_get_fpu": (
        Path("/srv/qubes-lab/tracker/patches/verified/saturation/s1-xen-boot/"
             "0006-x86-emul-acquire-MMX-FPU-context-and-use-stub-for-FE.patch"),
        ["get_fpu(X86EMUL_FPU_mmx)"],
    ),
}

LAB_ADVISORIES = [
    Path("/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/"
         "48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md"),
    Path("/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/"
         "37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md"),
    Path("/srv/qubes-lab/tracker/advisories/01-in-qubes-threat-model-qsb/"
         "00a-CRITICAL-xen-ioreq-p2m-host-page-uaf.md"),
    Path("/srv/qubes-lab/tracker/advisories/01-in-qubes-threat-model-qsb/"
         "00c-CRITICAL-xen-hvm-grant-p2m-type-safety-and-vcpu-time-uaf.md"),
    Path("/srv/qubes-lab/tracker/advisories/01-in-qubes-threat-model-qsb/"
         "00f-HIGH-xen-ring-minus-1-guest-host-panics.md"),
]

MODEL_ZERO_INDIRECT_FUNCTIONS = [
    "iommu_translate_dma_write",
    "usbip_unpack_and_submit_urb",
    "replace_grant_p2m_mapping_model",
    "get_paged_frame_model",
    "gnttab_revoke_foreign_access_model",
    "grant_table_map_foreign_pages_model",
    "hvm_ioreq_p2m_lifecycle_model",
    "x86_emulate_control_flow_model",
    "pv_emulate_sw_interrupt_model",
    "vmx_vmenter_vpid_ept_model",
]

XEN_SYMS_ZERO_INDIRECT_FUNCTIONS = [
    "pv_emulate_sw_interrupt",
    "pv_inject_event",
    "vmx_vmenter_helper",
    "vmx_invlpg",
    "vmx_cpu_up",
    "_vmx_cpu_up",
    "ept_sync_domain",
    "io_emul_stub_setup",
    "place_ret",
    "alloc_stub_page",
    "replace_grant_p2m_mapping",
    "get_paged_frame",
    "hvm_remove_ioreq_gfn",
    "arch_ioreq_server_disable",
    "amd_iommu_set_root_page_table",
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

    compilers = [cc for cc in ("gcc", "clang") if shutil.which(cc)]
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
        require("PRE_FIX_RING_MINUS_1_HYPERVISOR_RIP_CONTROLLED=0" in out, "Ring -1 RIP must be 0", out)
        require("PRE_FIX_SYSUSB_IOMMU_CROSS_DOMAIN_CODE_OVERWRITE=0" in out, "IOMMU sandbox must hold", out)
        require("PRE_FIX_X86_EMULATE_STUB_BRANCH_EMITTED=0" in out, "x86_emulate branch stub must be 0", out)
        require("PRE_FIX_DEFECTS_REPRODUCED=8/8" in out, "Expected 8/8 pre-fix defects reproduced", out)
        summary["runs"].append({"name": f"{cc}_pre_native", "exit_code": rc, "status": "PASS"})

        # 2. Pre-fix ASan + UBSan (suite + raw UAF probes)
        pre_san = tmpdir / f"{cc}_pre_asan_ubsan"
        rc, out = run_cmd([cc, *base_flags, *san_flags, str(C_SRC), "-o", str(pre_san)])
        require(rc == 0, f"{cc} pre-fix ASan/UBSan compile failed", out)

        rc, out = run_cmd([str(pre_san)], env=san_env)
        print(out.rstrip())
        require(rc == 1, f"{cc} pre-fix ASan/UBSan expected exit 1, got {rc}", out)
        require("PRE_FIX_DEFECTS_REPRODUCED=8/8" in out, "Expected 8/8 pre-fix defects under ASan", out)
        require("UndefinedBehaviorSanitizer" not in out, "Unexpected UBSan error", out)
        summary["runs"].append({"name": f"{cc}_pre_asan_ubsan", "exit_code": rc, "status": "PASS"})

        rc_u1, out_u1 = run_cmd([str(pre_san), "--probe-usbip-uaf"], env=san_env)
        print(f"[{cc}_pre_asan_usbip_p2_0002_uaf] exit={rc_u1} heap_uaf={'heap-use-after-free' in out_u1}")
        require(rc_u1 != 0 and "AddressSanitizer: heap-use-after-free" in out_u1,
                f"{cc} pre-fix ASan usbip p2/0002 probe did not catch heap-use-after-free", out_u1)
        summary["runs"].append({"name": f"{cc}_pre_asan_usbip_p2_0002_uaf", "exit_code": rc_u1, "status": "PASS"})

        rc_u2, out_u2 = run_cmd([str(pre_san), "--probe-ioreq-uaf"], env=san_env)
        print(f"[{cc}_pre_asan_ioreq_11325_uaf] exit={rc_u2} use_after_poison={'use-after-poison' in out_u2}")
        require(rc_u2 != 0 and "AddressSanitizer: use-after-poison" in out_u2,
                f"{cc} pre-fix ASan ioreq 11325 probe did not catch use-after-poison", out_u2)
        summary["runs"].append({"name": f"{cc}_pre_asan_ioreq_11325_uaf", "exit_code": rc_u2, "status": "PASS"})

        # 3. Post-fix native (-DFIX_APPLIED)
        post_bin = tmpdir / f"{cc}_post_native"
        rc, out = run_cmd([cc, *base_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_bin)])
        require(rc == 0, f"{cc} post-fix native compile failed", out)

        rc, out = run_cmd([str(post_bin)])
        print(out.rstrip())
        require(rc == 0, f"{cc} post-fix native expected exit 0, got {rc}", out)
        for tok in (
            "[01:M6a-USBIP-IOMMU] POST-FIX transfer_dma=0x80001000 mfn=0x401 ctrl_sg_rejected=1 cross_domain_code_overwrite=0 PC_CONTROLLED=0",
            "[02:M6b-11327-01-XSA543] POST-FIX mismatch_rc=-1 stale_ept_iommu_rw=0 ring_minus1_pc=0 grantor_PC_CONTROLLED=0",
            "[03:M6b-11327-09-GNTTAB-RO] POST-FIX ro_write_rc=-9 ioreq_write_rc=-9 mmio_eperm_rc=-9 PC_CONTROLLED=0",
            "[04:M6b-PV-F2-XENBUS] POST-FIX pinned_status=0xc0000001 recycled=0 100th_ok_status=0x00000000 handle0_leaked=0 PC_CONTROLLED=0",
            "[05:M6b-11325-IOREQ-EPT-IOMMU] POST-FIX pathA_rc=-16 PROBE_MAPPED=0 ept_mapped=0 iommu_mapped=0 PC_CONTROLLED=0",
            "[06:M12-X86-EMUL-STUB-ISOLATION] POST-FIX branch_families=16/16 stub_bytes_for_branches=0 wx_stub_ret_ok=1 fpu_get_fpu_ok=1 canary_hits=0 PC_CONTROLLED=0",
            "[07:M12-11327-05-PV-SW-INT] POST-FIX guest_rip=0x100001002 sw_vec=0x80 non_cd_gp=1 host_idt_untouched=1 PC_CONTROLLED=0",
            "[08:M12-37-MEDIUM-VMX-VPID0] POST-FIX vpid0_invept_executed=1 guest_ept_tlb_stale=0 host_vpid0_tlb_intact=1 host_rip_invariant=1 PC_CONTROLLED=0",
            "VERDICT_POST_FIX=M6_AND_M12_ISOLATION_PROVEN",
        ):
            require(tok in out, f"Missing post-fix token: {tok}", out)
        summary["runs"].append({"name": f"{cc}_post_native", "exit_code": rc, "status": "PASS"})

        # 4. Post-fix ASan + UBSan + LSan (-DFIX_APPLIED)
        post_san = tmpdir / f"{cc}_post_asan_ubsan"
        rc, out = run_cmd([cc, *base_flags, *san_flags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_san)])
        require(rc == 0, f"{cc} post-fix ASan/UBSan compile failed", out)

        rc, out = run_cmd([str(post_san)], env=san_env)
        print(out.rstrip())
        require(rc == 0, f"{cc} post-fix ASan/UBSan expected exit 0, got {rc}", out)
        require("AddressSanitizer" not in out and "UndefinedBehaviorSanitizer" not in out and "LeakSanitizer" not in out,
                "Unexpected sanitizer error in post-fix build", out)
        require("VERDICT_POST_FIX=M6_AND_M12_ISOLATION_PROVEN" in out, "Missing post-fix verdict token", out)

        # Confirm both raw UAF probes exit 0 cleanly post-fix under ASan/UBSan/LSan
        for probe_arg in ("--probe-usbip-uaf", "--probe-ioreq-uaf"):
            rc_p, out_p = run_cmd([str(post_san), probe_arg], env=san_env)
            require(rc_p == 0 and "Sanitizer" not in out_p,
                    f"{cc} post-fix ASan probe {probe_arg} failed", out_p)
        summary["runs"].append({"name": f"{cc}_post_asan_ubsan_lsan", "exit_code": rc, "status": "PASS"})

    # 5. Standalone ELF CFG verification on compiled .o objects (pre-fix & post-fix)
    fn_args = []
    for fn in MODEL_ZERO_INDIRECT_FUNCTIONS:
        fn_args.extend(["--fn", fn])

    for mode_tag, extra_defs in (("pre", []), ("post", ["-DFIX_APPLIED"])):
        obj_file = tmpdir / f"lane17e_{mode_tag}_noinline.o"
        rc, out = run_cmd([
            compilers[0], "-O2", "-fno-inline", "-g", "-Wall", "-Wextra", "-Werror",
            *extra_defs, "-c", str(C_SRC), "-o", str(obj_file),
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

    # Verify positive-control & W^X stub indirect-call counts on post-fix .o
    obj_post = tmpdir / "lane17e_post_noinline.o"
    rc_pos, out_pos = run_cmd([
        sys.executable, "-B", str(ELF_CFG_CHECK), str(obj_post),
        "--fn", "run_victim_code_page_dispatch",
        "--fn", "x86_emulate_wx_stub_model",
        "--json",
    ])
    require(rc_pos == 0, "Positive-control CFG query failed", out_pos)
    pos_cfg = json.loads(out_pos)["functions"]
    vfn = pos_cfg["run_victim_code_page_dispatch"]
    sfn = pos_cfg["x86_emulate_wx_stub_model"]
    require(len(vfn["dynamic_indirect_calls"]) + len(vfn["dynamic_indirect_jmps"]) == 1,
            f"Expected 1 indirect branch in run_victim_code_page_dispatch, got {vfn}")
    require(len(sfn["dynamic_indirect_calls"]) == 1 and len(sfn["dynamic_indirect_jmps"]) == 0,
            f"Expected 1 indirect call (W^X stub invoke) in x86_emulate_wx_stub_model, got {sfn}")
    print("[Harness CFG Separation Verified] 10/10 boundary & control-flow functions have "
          "0 indirect branches; W^X stub invoker & positive-control victim dispatch have 1 each.")
    summary["standalone_obj_cfg_verified"] = True

    return summary


def verify_lab_artifacts(require_lab: bool = False) -> dict:
    if not XEN_SYMS.is_file():
        require(not require_lab, f"--require-lab specified, but missing xen-syms: {XEN_SYMS}")
        print("\n[SKIP] AWS lab xen-syms / TCB / tracker cross-check (standalone clone mode)")
        return {"present": False, "skipped": True, "mode": "standalone_clone"}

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
            f"Expected >= {len(XEN_SYMS_ZERO_INDIRECT_FUNCTIONS)} matched symbols in xen-syms, got {cfg_data['functions_found']}")
    for fn_name, fn_rec in cfg_data["functions"].items():
        require(len(fn_rec["dynamic_indirect_jmps"]) == 0,
                f"Unexpected dynamic indirect jump in xen-syms {fn_name}: {fn_rec}")

    # Verify machine-level disassembly invariants in xen-syms
    pv_addr = int(cfg_data["functions"]["pv_emulate_sw_interrupt"]["address"], 16)
    rc_d1, dis_pv = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(pv_addr)}",
        f"--stop-address={hex(pv_addr + 0x160)}",
    ])
    require(rc_d1 == 0 and "$0xcd," in dis_pv and "0x80(%rbx)" in dis_pv and "<pv_inject_event>" in dis_pv,
            "pv_emulate_sw_interrupt disassembly missing INT $0xcd / regs->rip (+0x80) / pv_inject_event", dis_pv)

    vmx_addr = int(cfg_data["functions"]["vmx_vmenter_helper"]["address"], 16)
    rc_d2, dis_vmx = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(vmx_addr)}",
        f"--stop-address={hex(vmx_addr + 0x120)}",
    ])
    require(rc_d2 == 0 and "$0x681e,%eax" in dis_vmx and "vmwrite" in dis_vmx and "$0x6c16" not in dis_vmx,
            "vmx_vmenter_helper disassembly missing GUEST_RIP (0x681e) vmwrite or unexpectedly touched HOST_RIP (0x6c16)", dis_vmx)

    pret_addr = int(cfg_data["functions"]["place_ret"]["address"], 16)
    rc_d3, dis_pret = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(pret_addr)}",
        f"--stop-address={hex(pret_addr + 0x70)}",
    ])
    require(rc_d3 == 0 and "$0xc3,(%rdi)" in dis_pret and "$0xe9,(%rdi)" in dis_pret,
            "place_ret disassembly missing hardcoded 0xc3 ret / 0xe9 return-thunk jmp", dis_pret)

    rgnt_addr = int(cfg_data["functions"]["replace_grant_p2m_mapping"]["address"], 16)
    rc_d4, dis_rgnt = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(rgnt_addr)}",
        f"--stop-address={hex(rgnt_addr + 0x100)}",
    ])
    require(rc_d4 == 0 and "$0x7,%r13d" in dis_rgnt and "<p2m_remove_page>" in dis_rgnt,
            "replace_grant_p2m_mapping disassembly missing XSA-543 expected_type check", dis_rgnt)

    gpf_addr = int(cfg_data["functions"]["get_paged_frame"]["address"], 16)
    rc_d5, dis_gpf = run_cmd([
        "objdump", "-d", str(XEN_SYMS),
        f"--start-address={hex(gpf_addr)}",
        f"--stop-address={hex(gpf_addr + 0xa0)}",
    ])
    require(rc_d5 == 0 and "$0x3,%edx" in dis_gpf and "$0xf,%edx" in dis_gpf and "$0xfffffff7,%eax" in dis_gpf,
            "get_paged_frame disassembly missing 11327-09 p2m_ram_ro (3) / p2m_ioreq_server (15) -> GNTST_bad_page (-9)", dis_gpf)
    print("[xen-syms objdump] Verified pv_emulate_sw_interrupt, vmx_vmenter_helper, place_ret, "
          "replace_grant_p2m_mapping, and get_paged_frame machine instructions.")

    print("\n=== [Lab Cross-Check 2/3: Xen 4.19 x86_emulate & IOMMU TCB Primary-Source Audit] ===")
    x86_emul_c = TCB_XEN / "arch/x86/x86_emulate/x86_emulate.c"
    x86_fpu_c = TCB_XEN / "arch/x86/x86_emulate/fpu.c"
    x86_priv_h = TCB_XEN / "arch/x86/x86_emulate/private.h"
    smpboot_c = TCB_XEN / "arch/x86/smpboot.c"
    vtd_iommu_c = TCB_XEN / "drivers/passthrough/vtd/iommu.c"
    amd_iommu_c = TCB_XEN / "drivers/passthrough/amd/pci_amd_iommu.c"
    x86_iommu_c = TCB_XEN / "drivers/passthrough/x86/iommu.c"
    linux_hcd_c = TCB_LINUX / "drivers/usb/core/hcd.c"

    for p in (x86_emul_c, x86_fpu_c, x86_priv_h, smpboot_c, vtd_iommu_c, amd_iommu_c, x86_iommu_c, linux_hcd_c):
        require(p.is_file(), f"Missing TCB source file: {p}")

    emul_src = x86_emul_c.read_text(errors="replace")
    priv_src = x86_priv_h.read_text(errors="replace")
    smp_src = smpboot_c.read_text(errors="replace")

    # Verify W^X stub architecture in private.h & smpboot.c
    require("PAGE_HYPERVISOR_RX | MAP_SMALL_PAGES" in smp_src, "alloc_stub_page missing PAGE_HYPERVISOR_RX")
    require("memset((stb).ptr, 0xcc, STUB_BUF_SIZE / 2)" in priv_src, "get_stub missing 0xcc INT3 fill")
    require("place_endbr64(ptr)" in priv_src, "get_stub missing CET-IBT place_endbr64")
    require("_ASM_EXTABLE(.Lret%=, .Lfix%=)" in priv_src, "invoke_stub missing _ASM_EXTABLE exception fixup")

    # Extract each control-flow case block in x86_emulate.c and prove ZERO get_stub/init_prefixes/init_evex/invoke_stub!
    control_flow_anchors = [
        ("jcc_short", r"case 0x70 \.\.\. 0x7f:.*?break;"),
        ("call_far_abs", r"case 0x9a: /\* call \(far, absolute\) \*/.*?break;"),
        ("ret_near", r"case 0xc2: /\* ret imm16 \(near\) \*/.*?break;"),
        ("ret_far", r"case 0xca: /\* ret imm16 \(far\) \*/.*?break;"),
        ("sw_int_family", r"case 0xcc: /\* int3 \*/.*?goto done;"),
        ("iret", r"case 0xcf: /\* iret \*/.*?break;\s*\}"),
        ("loop_family", r"case 0xe0 \.\.\. 0xe2:.*?case 0xe3:.*?break;"),
        ("call_near", r"case 0xe8: /\* call \(near\) \*/.*?goto push;\s*\}"),
        ("jmp_rel", r"case 0xe9: /\* jmp \(near\) \*/.*?break;"),
        ("jmp_far_abs", r"case 0xea: /\* jmp \(far, absolute\) \*/.*?break;"),
        ("grp5_ind_call_jmp", r"case 2: /\* call \(near\) \*/.*?goto far_jmp;"),
        ("syscall", r"case X86EMUL_OPC\(0x0f, 0x05\): /\* syscall \*/.*?singlestep = _regs\.eflags & X86_EFLAGS_TF;\s*break;"),
        ("sysret", r"case X86EMUL_OPC\(0x0f, 0x07\): /\* sysret \*/.*?singlestep = _regs\.eflags & X86_EFLAGS_TF;\s*break;"),
        ("sysenter", r"case X86EMUL_OPC\(0x0f, 0x34\): /\* sysenter \*/.*?singlestep = _regs\.eflags & X86_EFLAGS_TF;\s*break;"),
        ("sysexit", r"case X86EMUL_OPC\(0x0f, 0x35\): /\* sysexit \*/.*?singlestep = _regs\.eflags & X86_EFLAGS_TF;\s*break;"),
        ("jcc_near", r"case X86EMUL_OPC\(0x0f, 0x80\) \.\.\. X86EMUL_OPC\(0x0f, 0x8f\):.*?break;"),
    ]
    stub_tokens = ("get_stub", "init_prefixes", "init_evex", "invoke_stub", "emulate_stub")
    for label, pat in control_flow_anchors:
        m = re.search(pat, emul_src, flags=re.DOTALL)
        require(m is not None, f"Failed to locate control-flow handler {label} in x86_emulate.c")
        block = m.group(0)
        for st_tok in stub_tokens:
            require(st_tok not in block, f"Control-flow handler {label} unexpectedly referenced {st_tok}!")

    # Verify IOMMU domain isolation primitives in TCB
    require("remove_xen_ranges(map)" in x86_iommu_c.read_text(errors="replace"),
            "x86/iommu.c missing remove_xen_ranges(map)")
    require("domain_context_mapping_one(" in vtd_iommu_c.read_text(errors="replace"),
            "vtd/iommu.c missing domain_context_mapping_one")
    require("amd_iommu_set_root_page_table(" in amd_iommu_c.read_text(errors="replace"),
            "pci_amd_iommu.c missing amd_iommu_set_root_page_table")
    require("if (urb->transfer_flags & URB_NO_TRANSFER_DMA_MAP)" in linux_hcd_c.read_text(errors="replace"),
            "linux-6.18 drivers/usb/core/hcd.c missing URB_NO_TRANSFER_DMA_MAP check")
    print("[TCB Source Audit] Verified 16/16 x86_emulate control-flow handlers emit 0 Ring -1 stub calls, "
          "W^X PAGE_HYPERVISOR_RX + 0xcc + place_ret stub invariants hold, and VT-d/AMD-Vi IOMMU isolates Xen/domains.")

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

    print(f"[Verified Patches Audit] All {len(patch_hashes)} verified M6/M12 patches & "
          f"{len(LAB_ADVISORIES)} advisories verified.")

    return {
        "present": True,
        "xen_syms": str(XEN_SYMS),
        "xen_syms_sha256": xen_syms_sha256,
        "xen_syms_zero_indirect_functions_matched": cfg_data["functions_found"],
        "x86_emulate_control_flow_handlers_audited": len(control_flow_anchors),
        "verified_patches": patch_hashes,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 17e (M6 & M12) Obscure PC-Control Proof Runner")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require AWS lab /srv/qubes-lab xen-syms, TCB sources, and verified patches",
    )
    args = ap.parse_args()

    tmpdir = Path(tempfile.mkdtemp(prefix=f"pc_lane17e_{os.getpid()}_"))
    try:
        c_res = verify_c_harness(tmpdir)
        lab_res = verify_lab_artifacts(require_lab=args.require_lab)
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)

    require(not tmpdir.exists(), f"Temp directory was not cleaned up: {tmpdir}")
    # Assert zero ELF/.o/__pycache__ left behind in tests/
    leftover = [
        p.name for p in TESTS_DIR.iterdir()
        if p.name == "__pycache__" or p.suffix in (".o", ".out", ".so", ".pyc")
    ]
    require(not leftover, f"Unexpected build/cache artifacts in {TESTS_DIR}: {leftover}")

    print("\n=== LANE-17E (M6 & M12: DMA/IOMMU/GRANT & XEN RING -1 X86_EMULATE/VPID) ALL CHECKS PASSED ===")
    print(json.dumps({
        "c_harness": c_res,
        "lab_cross_check": {
            k: v for k, v in lab_res.items() if k != "verified_patches"
        },
        "verified_patches_count": len(lab_res.get("verified_patches", {})),
    }, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
