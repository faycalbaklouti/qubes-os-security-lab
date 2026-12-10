#!/usr/bin/env python3
"""
Verification Runner for Lane 19 (lane-19-chain-hvm-stubdom-xen-dom0):
Multi-Stage HVM -> QEMU Stubdomain -> Xen 4.19 -> Cross-Domain / Xenheap
Regression Test Suite (Model C1-A & Model C1-B).

Strictly defensive and non-weaponized:
  1. Compiles and runs tests/test_chain_hvm_stubdom_xen.c across gcc and clang
     in both native (-O2 -g -Wall -Wextra -Werror) and sanitizer
     (-fsanitize=address,undefined, adding -fno-sanitize=function on clang)
     configurations across four preprocessor gates:
       - pre-fix baseline (no -DFIX_*)
       - -DFIX_STAGE1_QEMU (independent Stage-1 QEMU device-model mitigation)
       - -DFIX_STAGE2_XEN  (independent Stage-2 Xen #11325 ioreq P2M mitigation)
       - -DFIX_APPLIED     (combined Stage-1 + Stage-2 + Model C1-B Xen fixes)
  2. Runs common/elf_cfg_check.py against compiled standalone .o objects to
     verify 0 dynamic indirect branches across all 22 modeled hypervisor
     functions and 1 indirect branch in each positive-control callback helper.
  3. Cross-checks compiled lab ELF binaries (xen-syms & qemu-system-i386) when
     mounted (or fails closed when --require-lab is passed and /srv/qubes-lab
     is unmounted).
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

os.environ["PYTHONDONTWRITEBYTECODE"] = "1"
sys.dont_write_bytecode = True

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
C_SRC = TESTS_DIR / "test_chain_hvm_stubdom_xen.c"

COMMON_CANDIDATES = [
    LANE_DIR.parent / "common",
    Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
    Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
]

XEN_SYMS = Path("/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms")
XEN_SYMS_P1B_PATCHED = Path("/srv/qubes-lab/runs/post-sat-20261204/p1b-xen-rest/build/patched/xen-syms")
QEMU_UNPATCHED = Path("/srv/qubes-lab/runs/wave4-xen-qemu/qemu-902-build/qemu-system-i386")
QEMU_PATCHED_ASAN = Path("/srv/qubes-lab/runs/post-sat-20261204/p3-qemu/build/asan/qemu-system-i386")

STANDALONE_HYPERVISOR_ZERO_INDIRECT_FNS = [
    "xsm_default_action",
    "xsm_dm_op",
    "hvm_unmap_ioreq_gfn",
    "hvm_map_ioreq_gfn",
    "hvm_remove_ioreq_gfn",
    "hvm_add_ioreq_gfn",
    "ioreq_server_enable",
    "ioreq_server_disable",
    "ioreq_server_deinit",
    "dmop_create_ioreq_server",
    "dmop_get_ioreq_server_info",
    "dmop_set_ioreq_server_state",
    "dmop_destroy_ioreq_server",
    "guest_remove_page",
    "pt_irq_create_bind",
    "pt_irq_destroy_bind",
    "dpci_softirq",
    "hvm_dirq_assist",
    "vioapic_update_EOI",
    "msixtbl_addr_to_desc",
    "msixtbl_write",
    "msi_free_irq",
]

POSITIVE_CONTROL_CALLBACK_FNS = [
    "run_stage3a_victim_dispatch",
    "sim_xen_timer_softirq_action",
]

XEN_SYMS_ZERO_INDIRECT_FNS = [
    "dm_op",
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
    "dpci_softirq",
    "msixtbl_addr_to_desc",
    "msixtbl_write",
]


def resolve_common_dir() -> Path:
    for cand in COMMON_CANDIDATES:
        if (cand / "pc_guard.h").is_file() and (cand / "elf_cfg_check.py").is_file():
            return cand
    raise FileNotFoundError(
        "Could not locate common/{pc_guard.h,elf_cfg_check.py} in relative or lab paths"
    )


def require(cond: bool, msg: str, output: str = "") -> None:
    if not cond:
        print(f"ASSERTION FAILED: {msg}", file=sys.stderr)
        if output:
            print("--- captured output ---", file=sys.stderr)
            print(output[-3000:], file=sys.stderr)
        raise AssertionError(msg)


def run_cmd(cmd, env=None):
    cmd_list = [str(x) for x in cmd]
    if (
        cmd_list
        and Path(cmd_list[0]).name.startswith("clang")
        and any("-fsanitize=" in x and "undefined" in x for x in cmd_list)
        and "-fno-sanitize=function" not in cmd_list
    ):
        cmd_list.append("-fno-sanitize=function")
    proc = subprocess.run(
        cmd_list,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        errors="replace",
        env=env,
    )
    return proc.returncode, proc.stdout


def parse_kv_tokens(output: str) -> dict:
    kv = {}
    for line in output.splitlines():
        s = line.strip()
        if re.match(r"^[A-Z0-9_]+=-?\d+$", s) or re.match(r"^[A-Z0-9_]+=[A-Za-z0-9_]+$", s):
            k, v = s.split("=", 1)
            kv[k] = v
    return kv


def verify_c_matrix(tmpdir: Path, common_dir: Path) -> dict:
    pc_guard_h = common_dir / "pc_guard.h"
    elf_cfg_check = common_dir / "elf_cfg_check.py"
    require(C_SRC.is_file(), f"Missing C source: {C_SRC}")
    require(pc_guard_h.is_file(), f"Missing pc_guard.h: {pc_guard_h}")
    require(elf_cfg_check.is_file(), f"Missing elf_cfg_check.py: {elf_cfg_check}")

    compilers = [cc for cc in ("gcc", "clang") if shutil.which(cc)]
    require(len(compilers) >= 1, "Neither gcc nor clang found in PATH")

    base_flags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror", f"-I{common_dir}"]
    san_base = ["-fsanitize=address,undefined", "-fno-sanitize-recover=all", "-fno-omit-frame-pointer"]

    env_san_noleak = dict(
        os.environ,
        ASAN_OPTIONS="detect_leaks=0:halt_on_error=1",
        UBSAN_OPTIONS="print_stacktrace=0:halt_on_error=1",
    )
    env_san_leak = dict(
        os.environ,
        ASAN_OPTIONS="detect_leaks=1:halt_on_error=1",
        UBSAN_OPTIONS="print_stacktrace=1:halt_on_error=1",
    )

    matrix_summary = {
        "compilers": compilers,
        "runs": [],
        "standalone_cfg_verified": False,
    }

    for cc in compilers:
        san_flags = list(san_base)
        if cc.startswith("clang"):
            san_flags.append("-fno-sanitize=function")

        for mode_label, extra_cflags, is_san in (
            ("native", [], False),
            ("asan_ubsan", san_flags, True),
        ):
            print(f"\n=== [Compiler={cc} Mode={mode_label}] ===")

            # 1. Pre-fix baseline (no -DFIX_*)
            pre_bin = tmpdir / f"{cc}_{mode_label}_prefix"
            rc, out = run_cmd([cc, *base_flags, *extra_cflags, str(C_SRC), "-o", str(pre_bin)])
            require(rc == 0, f"{cc} {mode_label} pre-fix compile failed", out)

            run_env = env_san_noleak if is_san else None

            # 1a. Stage 1 isolated unit test
            rc, out = run_cmd([str(pre_bin), "--suite", "c1a-stage1"], env=run_env)
            print(out.rstrip())
            kv = parse_kv_tokens(out)
            require(rc == 0, f"{cc} {mode_label} pre-fix c1a-stage1 failed", out)
            require(kv.get("C1A_STAGE1_STATIC_BMDMA_CANARY_HITS") == "0", "Static BMDMA hit canary", out)
            require(kv.get("C1A_STAGE1_BMDMA_UNIT_PC") == "1", "Expected BMDMA unit PC=1 pre-fix", out)
            require(kv.get("C1A_STAGE1_STUBDOM_PC") == "1", "Expected stage1_stubdom_pc=1 pre-fix", out)

            # 1b. Full 3-Stage Chain (Stage 1 -> Stage 2 -> Stage 3a & Stage 3b)
            rc, out = run_cmd([str(pre_bin), "--suite", "c1a-chain"], env=run_env)
            print(out.rstrip())
            kv = parse_kv_tokens(out)
            require(rc == 0, f"{cc} {mode_label} pre-fix c1a-chain failed", out)
            require(kv.get("C1A_XSM_DM_OP_DOM0_RC") == "-1", "xsm_dm_op(domid=0) must return -EPERM (-1)", out)
            require(kv.get("C1A_STAGE2_STALE_P2M_MAPPED") == "1", "Expected stale_p2m_mapped=1 pre-fix", out)
            require(kv.get("C1A_STAGE3A_MFN") == "0", "Expected Stage 3a MFN 0 reuse pre-fix", out)
            require(kv.get("C1A_STAGE3A_VICTIM_PC") == "1", "Expected stage3a_victim_pc=1 pre-fix", out)
            require(kv.get("C1A_STAGE3B_MFN") == "0", "Expected Stage 3b MFN 0 reuse pre-fix", out)
            require(
                kv.get("C1A_STAGE3B_XENHEAP_VCPU_TIMER_PC") == "1",
                "Expected stage3b_xenheap_vcpu_timer_pc=1 pre-fix",
                out,
            )
            require(kv.get("C1A_CHAIN_TOTAL_CANARY_HITS") == "2", "Expected 2 chain canary hits pre-fix", out)

            # 1c. Model C1-B 2-Stage passthrough bounds & MSI-X RCU lifetime
            rc, out = run_cmd([str(pre_bin), "--suite", "c1b"], env=run_env)
            print(out.rstrip())
            kv = parse_kv_tokens(out)
            require(rc == 0, f"{cc} {mode_label} pre-fix c1b failed", out)
            require(kv.get("C1B_TOTAL_CANARY_HITS") == "0", "Expected 0 canary hits in C1-B pre-fix", out)
            require(kv.get("C1B_OBSERVED_PC_CONTROLLED_COUNT") == "0", "Unexpected PC control in C1-B", out)
            require(
                kv.get("C1B_PRE_FIX_BOUNDS_LIFETIME_FAULTS_OBSERVED") == "3",
                "Expected 3 pre-fix bounds/lifetime faults in C1-B",
                out,
            )
            if is_san:
                require(
                    "AddressSanitizer: heap-buffer-overflow" in out
                    and "AddressSanitizer: heap-use-after-free" in out,
                    f"{cc} ASan pre-fix C1-B missing heap-buffer-overflow or heap-use-after-free",
                    out,
                )
                require(
                    kv.get("C1B_PC_UNKNOWN_SANITIZER_EXIT_COUNT") == "3",
                    "Expected 3 PC_CONTROLLED=UNKNOWN sanitizer abort records in C1-B ASan pre-fix",
                    out,
                )
            else:
                require(
                    kv.get("C1B_PC_UNKNOWN_SANITIZER_EXIT_COUNT") == "0",
                    "Expected 0 pc_unknown records in C1-B native pre-fix",
                    out,
                )

            matrix_summary["runs"].append({"build": f"{cc}_{mode_label}_prefix", "status": "PASS"})

            # 2. Independent Stage-1 QEMU Fix (-DFIX_STAGE1_QEMU)
            s1_bin = tmpdir / f"{cc}_{mode_label}_fix_stage1"
            rc, out = run_cmd(
                [cc, *base_flags, *extra_cflags, "-DFIX_STAGE1_QEMU", str(C_SRC), "-o", str(s1_bin)]
            )
            require(rc == 0, f"{cc} {mode_label} -DFIX_STAGE1_QEMU compile failed", out)

            for sub_suite in ("c1a-stage1", "c1a-chain"):
                rc, out = run_cmd([str(s1_bin), "--suite", sub_suite], env=env_san_leak if is_san else None)
                print(out.rstrip())
                kv = parse_kv_tokens(out)
                require(rc == 0, f"{cc} {mode_label} -DFIX_STAGE1_QEMU {sub_suite} failed", out)
                if sub_suite == "c1a-stage1":
                    require(kv.get("C1A_STAGE1_BMDMA_UNIT_PC") == "0", "BMDMA unit PC != 0 under FIX_STAGE1", out)
                    require(kv.get("C1A_STAGE1_STUBDOM_PC") == "0", "stage1_stubdom_pc != 0 under FIX_STAGE1", out)
                else:
                    require(kv.get("C1A_STAGE1_DM_REACHED") == "0", "DM relay reached under FIX_STAGE1", out)
                    require(kv.get("C1A_STAGE3A_VICTIM_PC") == "0", "stage3a != 0 under FIX_STAGE1", out)
                    require(
                        kv.get("C1A_STAGE3B_XENHEAP_VCPU_TIMER_PC") == "0",
                        "stage3b != 0 under FIX_STAGE1",
                        out,
                    )
                    require(
                        kv.get("C1A_CHAIN_TOTAL_CANARY_HITS") == "0",
                        "Expected 0 canary hits under -DFIX_STAGE1_QEMU",
                        out,
                    )
            matrix_summary["runs"].append({"build": f"{cc}_{mode_label}_fix_stage1_qemu", "status": "PASS"})

            # 3. Independent Stage-2 Xen #11325 Fix (-DFIX_STAGE2_XEN)
            s2_bin = tmpdir / f"{cc}_{mode_label}_fix_stage2"
            rc, out = run_cmd(
                [cc, *base_flags, *extra_cflags, "-DFIX_STAGE2_XEN", str(C_SRC), "-o", str(s2_bin)]
            )
            require(rc == 0, f"{cc} {mode_label} -DFIX_STAGE2_XEN compile failed", out)

            rc, out = run_cmd([str(s2_bin), "--suite", "c1a-chain"], env=env_san_leak if is_san else None)
            print(out.rstrip())
            kv = parse_kv_tokens(out)
            require(rc == 0, f"{cc} {mode_label} -DFIX_STAGE2_XEN c1a-chain failed", out)
            require(kv.get("C1A_XSM_DM_OP_DOM0_RC") == "-1", "xsm_dm_op(domid=0) != -1", out)
            require(kv.get("C1A_STAGE1_DM_REACHED") == "1", "Expected Stage 1 active when testing FIX_STAGE2 alone", out)
            require(kv.get("C1A_STAGE2_GET_INFO_RC") == "-16", "Expected -EBUSY (-16) under FIX_STAGE2", out)
            require(kv.get("C1A_STAGE2_PROBE_MAPPED") == "0", "Expected PROBE_MAPPED=0 under FIX_STAGE2", out)
            require(kv.get("C1A_STAGE2_STALE_P2M_MAPPED") == "0", "Expected stale_p2m_mapped=0 under FIX_STAGE2", out)
            require(kv.get("C1A_STAGE3A_WRITE_RC") == "-14", "Expected -EFAULT (-14) on 3a write", out)
            require(kv.get("C1A_STAGE3B_WRITE_RC") == "-14", "Expected -EFAULT (-14) on 3b write", out)
            require(kv.get("C1A_STAGE3A_VICTIM_PC") == "0", "stage3a != 0 under FIX_STAGE2", out)
            require(kv.get("C1A_STAGE3B_XENHEAP_VCPU_TIMER_PC") == "0", "stage3b != 0 under FIX_STAGE2", out)
            require(
                kv.get("C1A_CHAIN_TOTAL_CANARY_HITS") == "0",
                "Expected 0 canary hits under -DFIX_STAGE2_XEN",
                out,
            )
            require("[c1a_stage2_all_5_orderings]" in out, "Missing 5-ordering verification line", out)
            matrix_summary["runs"].append({"build": f"{cc}_{mode_label}_fix_stage2_xen", "status": "PASS"})

            # 4. Full Combined Post-Fix (-DFIX_APPLIED across Model C1-A + Model C1-B)
            post_bin = tmpdir / f"{cc}_{mode_label}_fix_applied"
            rc, out = run_cmd(
                [cc, *base_flags, *extra_cflags, "-DFIX_APPLIED", str(C_SRC), "-o", str(post_bin)]
            )
            require(rc == 0, f"{cc} {mode_label} -DFIX_APPLIED compile failed", out)

            rc, out = run_cmd([str(post_bin), "--suite", "all"], env=env_san_leak if is_san else None)
            print(out.rstrip())
            kv = parse_kv_tokens(out)
            require(rc == 0, f"{cc} {mode_label} -DFIX_APPLIED --suite all failed", out)
            require(
                "AddressSanitizer" not in out
                and "UndefinedBehaviorSanitizer" not in out
                and "LeakSanitizer" not in out,
                f"Unexpected sanitizer output in {cc} {mode_label} -DFIX_APPLIED",
                out,
            )
            require(kv.get("C1A_STAGE1_STUBDOM_PC") == "0", "Post-fix stage1_stubdom_pc != 0", out)
            require(kv.get("C1A_CHAIN_TOTAL_CANARY_HITS") == "0", "Post-fix chain canary_hits != 0", out)
            require(kv.get("C1B_TOTAL_CANARY_HITS") == "0", "Post-fix C1-B canary_hits != 0", out)
            require(kv.get("C1B_OBSERVED_PC_CONTROLLED_COUNT") == "0", "Post-fix C1-B PC_CONTROLLED != 0", out)
            require(kv.get("C1B_PC_UNKNOWN_SANITIZER_EXIT_COUNT") == "0", "Post-fix C1-B pc_unknown != 0", out)
            require(kv.get("LANE_19_C_SUITE_ALL_OK") == "1", "Missing LANE_19_C_SUITE_ALL_OK=1", out)
            matrix_summary["runs"].append({"build": f"{cc}_{mode_label}_fix_applied", "status": "PASS"})

    # 5. Standalone .o Static ELF CFG check (pre & post across gcc/clang)
    fn_args = []
    for fn in STANDALONE_HYPERVISOR_ZERO_INDIRECT_FNS:
        fn_args.extend(["--fn", fn])

    for cc in compilers:
        for tag, defs in (("pre", []), ("post", ["-DFIX_APPLIED"])):
            obj = tmpdir / f"{cc}_standalone_{tag}.o"
            rc, out = run_cmd(
                [cc, "-O2", "-fno-inline", "-g", "-Wall", "-Wextra", "-Werror", f"-I{common_dir}", *defs, "-c", str(C_SRC), "-o", str(obj)]
            )
            require(rc == 0, f"{cc} standalone {tag}.o compile failed", out)

            rc, out = run_cmd(
                [sys.executable, "-B", str(elf_cfg_check), str(obj), *fn_args, "--assert-zero-indirect-calls"]
            )
            require(rc == 0, f"elf_cfg_check failed on {cc} {tag}.o hypervisor functions", out)

        post_obj = tmpdir / f"{cc}_standalone_post.o"
        pos_args = []
        for fn in POSITIVE_CONTROL_CALLBACK_FNS:
            pos_args.extend(["--fn", fn])
        rc, out = run_cmd([sys.executable, "-B", str(elf_cfg_check), str(post_obj), *pos_args, "--json"])
        require(rc == 0, f"Positive-control CFG query failed on {cc}_standalone_post.o", out)
        pos_data = json.loads(out)
        for pfn in POSITIVE_CONTROL_CALLBACK_FNS:
            matches = [v for k, v in pos_data["functions"].items() if k == pfn or k.split(".")[0] == pfn]
            require(len(matches) >= 1, f"Missing positive-control symbol {pfn} in {cc}_standalone_post.o")
            branches = sum(len(m["dynamic_indirect_calls"]) + len(m["dynamic_indirect_jmps"]) for m in matches)
            require(branches >= 1, f"Expected >=1 indirect branch in {cc}:{pfn}, got {branches}")

    print(
        f"\n[Standalone Object Static CFG] Verified 0 dynamic indirect branches across "
        f"{len(STANDALONE_HYPERVISOR_ZERO_INDIRECT_FNS)} hypervisor functions and 1 indirect branch "
        f"in each of {len(POSITIVE_CONTROL_CALLBACK_FNS)} positive-control helpers."
    )
    matrix_summary["standalone_cfg_verified"] = True
    return matrix_summary


def parse_xen_syms_rodata_bounds(xen_syms: Path) -> dict:
    rc, out = run_cmd(["nm", "-n", str(xen_syms)])
    require(rc == 0, f"nm -n failed on {xen_syms}", out)
    wanted = {"_srodata", "_erodata", "__ro_after_init_start", "__ro_after_init_end", "hvm_funcs"}
    addrs = {}
    for line in out.splitlines():
        parts = line.strip().split()
        if len(parts) >= 3 and parts[2] in wanted:
            addrs[parts[2]] = int(parts[0], 16)
    require(wanted.issubset(addrs.keys()), f"Missing expected rodata/hvm_funcs symbols in {xen_syms}: {addrs}")
    require(
        addrs["_srodata"] <= addrs["__ro_after_init_start"] <= addrs["hvm_funcs"]
        < addrs["__ro_after_init_end"] <= addrs["_erodata"],
        f"hvm_funcs is outside post-boot read-only [_srodata, _erodata): {addrs}",
    )
    return addrs


def verify_lab_artifacts(common_dir: Path, require_lab: bool = False) -> dict:
    elf_cfg_check = common_dir / "elf_cfg_check.py"

    if not XEN_SYMS.is_file() or not QEMU_UNPATCHED.is_file():
        require(
            not require_lab,
            f"--require-lab specified, but lab ELF binaries are unavailable: "
            f"xen_syms={XEN_SYMS.is_file()} qemu={QEMU_UNPATCHED.is_file()}",
        )
        print("\n[SKIP] Lab ELF binary cross-check (/srv/qubes-lab not mounted; standalone clone mode)")
        return {"present": False, "skipped": True, "mode": "standalone_clone"}

    print("\n=== [Lab Cross-Check: xen-syms & qemu-system-i386 Static ELF CFG] ===")

    # 1 & 2. Single-pass elf_cfg_check on xen-syms covering dm_op, 11 ioreq symbols,
    #        dpci_softirq, MSI-X symbols, and pt_irq_{create,destroy}_bind
    ro_syms = parse_xen_syms_rodata_bounds(XEN_SYMS)
    all_xen_fns = list(dict.fromkeys([*XEN_SYMS_ZERO_INDIRECT_FNS, "pt_irq_create_bind", "pt_irq_destroy_bind"]))
    fn_args = []
    for fn in all_xen_fns:
        fn_args.extend(["--fn", fn])
    rc, out_pt = run_cmd(
        [
            sys.executable,
            "-B",
            str(elf_cfg_check),
            str(XEN_SYMS),
            *fn_args,
            "--allow-missing",
            "--json",
        ]
    )
    require(rc == 0, "elf_cfg_check --json failed on xen-syms", out_pt)
    pt_cfg = json.loads(out_pt)
    found_n = pt_cfg["functions_found"]
    require(found_n >= 17, f"Expected >=17 matched xen-syms functions, got {found_n}")
    for fn_key, frec in pt_cfg["functions"].items():
        base = fn_key.split(".")[0]
        if base in ("pt_irq_create_bind", "pt_irq_destroy_bind") and not fn_key.endswith(".cold"):
            continue
        require(
            len(frec["dynamic_indirect_calls"]) == 0 and len(frec["dynamic_indirect_jmps"]) == 0,
            f"Unexpected dynamic indirect branch in xen-syms:{fn_key}: {frec}",
        )

    dpci_rec = pt_cfg["functions"]["dpci_softirq"]
    require(
        len(dpci_rec["dynamic_indirect_calls"]) == 0 and len(dpci_rec["dynamic_indirect_jmps"]) == 0,
        f"dpci_softirq had unexpected indirect branches: {dpci_rec}",
    )

    hvm_pi_slot = ro_syms["hvm_funcs"] + 0x1D8
    comment_re = re.compile(r"#\s*([0-9a-fA-F]+)\s+<hvm_funcs\+0x1d8>")
    for fn_name in ("pt_irq_create_bind", "pt_irq_destroy_bind"):
        frec = pt_cfg["functions"][fn_name]
        require(len(frec["dynamic_indirect_jmps"]) == 0, f"{fn_name} had unexpected indirect jmps: {frec}")
        icalls = frec["dynamic_indirect_calls"]
        require(len(icalls) == 1, f"Expected 1 RIP-relative hvm_funcs call in {fn_name}, got {icalls}")
        ops = icalls[0]["operands"]
        m = comment_re.search(ops)
        require(
            "(%rip)" in ops and m is not None and int(m.group(1), 16) == hvm_pi_slot,
            f"{fn_name} indirect call does not target post-boot RO hvm_funcs+0x1d8: {icalls[0]}",
        )
        require(
            ro_syms["_srodata"] <= int(m.group(1), 16) < ro_syms["_erodata"],
            f"{fn_name} target {m.group(1)} outside .rodata",
        )

    print(
        f"[xen-syms pt_irq/dpci] Verified dpci_softirq has 0 indirect branches, and "
        f"pt_irq_{{create,destroy}}_bind have 0 register/heap indirect branches (sole (%rip) "
        f"call targets hvm_funcs+0x1d8 @ {hex(hvm_pi_slot)} inside post-boot RO .rodata "
        f"[{hex(ro_syms['_srodata'])}, {hex(ro_syms['_erodata'])} ))."
    )

    p1b_post_rcu_verified = False
    if XEN_SYMS_P1B_PATCHED.is_file():
        rc_nm_p, out_nm_p = run_cmd(["nm", str(XEN_SYMS_P1B_PATCHED)])
        require(
            rc_nm_p == 0 and " free_msi_entry" in out_nm_p,
            "Patched p1b xen-syms missing free_msi_entry RCU callback symbol",
            out_nm_p,
        )
        p1b_post_rcu_verified = True
        print("[patched/xen-syms] Verified free_msi_entry RCU callback symbol in patched Xen 4.19 binary.")

    # 3. Inspect compiled qemu-system-i386 hardening (PIE + Full RELRO) & Stage-1 functions
    rc_eh, out_eh = run_cmd(["readelf", "-W", "-h", "-l", "-d", str(QEMU_UNPATCHED)])
    require(rc_eh == 0, f"readelf failed on {QEMU_UNPATCHED}", out_eh)
    require(
        "DYN (Position-Independent Executable" in out_eh
        and "GNU_RELRO" in out_eh
        and "BIND_NOW" in out_eh,
        "qemu-system-i386 missing expected PIE or Full RELRO (GNU_RELRO + BIND_NOW) headers",
        out_eh,
    )

    rc_q, out_q = run_cmd(
        [
            sys.executable,
            "-B",
            str(elf_cfg_check),
            str(QEMU_UNPATCHED),
            "--fn",
            "ide_set_sector",
            "--fn",
            "bmdma_cmd_writeb",
            "--fn",
            "lsi_execute_script",
            "--json",
        ]
    )
    require(rc_q == 0, "elf_cfg_check failed on unpatched qemu-system-i386", out_q)
    q_cfg = json.loads(out_q)["functions"]
    require(len(q_cfg["ide_set_sector"]["dynamic_indirect_calls"]) == 0, "ide_set_sector unexpected icall")
    require(len(q_cfg["lsi_execute_script"]["dynamic_indirect_calls"]) == 0, "lsi_execute_script unexpected icall")
    require(len(q_cfg["bmdma_cmd_writeb"]["dynamic_indirect_calls"]) == 1, "bmdma_cmd_writeb expected 1 dma_cb icall")

    patched_asan_qemu_verified = False
    if QEMU_PATCHED_ASAN.is_file():
        rc_nm_q, out_nm_q = run_cmd(["nm", str(QEMU_PATCHED_ASAN)])
        require(
            rc_nm_q == 0 and " bmdma_cmd_writeb" in out_nm_q and " bmdma_reset" in out_nm_q,
            "Patched ASan qemu-system-i386 missing expected BMDMA symbols",
        )
        patched_asan_qemu_verified = True

    print(
        f"[qemu-system-i386] Verified PIE + Full RELRO (GNU_RELRO + BIND_NOW), "
        f"ide_set_sector (0 icalls), lsi_execute_script (0 icalls), bmdma_cmd_writeb (1 dma_cb icall), "
        f"patched_asan_qemu_verified={patched_asan_qemu_verified}."
    )

    return {
        "present": True,
        "xen_syms": str(XEN_SYMS),
        "xen_syms_sha256": hashlib.sha256(XEN_SYMS.read_bytes()).hexdigest(),
        "hvm_funcs_rodata_slot": hex(hvm_pi_slot),
        "p1b_patched_xen_syms_rcu_symbol_verified": p1b_post_rcu_verified,
        "qemu_unpatched": str(QEMU_UNPATCHED),
        "qemu_pie_full_relro": True,
        "qemu_patched_asan_verified": patched_asan_qemu_verified,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 19 Multi-Stage HVM->Stubdom->Xen->Dom0 Regression Runner")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Fail closed if /srv/qubes-lab compiled xen-syms or qemu-system-i386 binaries are absent",
    )
    ap.add_argument("--json-out", default="", help="Optional path to write structured run summary JSON")
    args = ap.parse_args()

    tmpdir = Path(tempfile.mkdtemp(prefix=f"pc_lane19_{os.getpid()}_", dir="/tmp"))
    try:
        common_dir = resolve_common_dir()
        c_summary = verify_c_matrix(tmpdir, common_dir)
        lab_summary = verify_lab_artifacts(common_dir, require_lab=args.require_lab)
        payload = {
            "lane": "lane-19-chain-hvm-stubdom-xen-dom0",
            "status": "PASS",
            "c_matrix": c_summary,
            "lab_cross_check": lab_summary,
        }
        if args.json_out:
            Path(args.json_out).write_text(json.dumps(payload, indent=2) + "\n", encoding="utf-8")
    except Exception as exc:
        print(f"LANE_19_FAILED: {exc}", file=sys.stderr)
        return 1
    finally:
        shutil.rmtree(tmpdir, ignore_errors=True)

    if tmpdir.exists():
        print(f"ERROR: temporary directory not cleaned up: {tmpdir}", file=sys.stderr)
        return 1

    print("\n=== LANE-19 (lane-19-chain-hvm-stubdom-xen-dom0) ALL CHECKS PASSED ===")
    return 0


if __name__ == "__main__":
    sys.exit(main())
