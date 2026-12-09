import json
#!/usr/bin/env python3
"""
Standalone portable verification runner for Lane 04:
  - Compiles & executes test_pc_11327_xen_and_xenstored.c (pre-fix vs -DFIX_APPLIED)
    under both pc_guard (-O2 -g -Wall -Wextra -Werror) and ASan+UBSan+LSan
    (-fsanitize=address,undefined) across gcc and clang (if available).
  - Runs common/elf_cfg_check.py against compiled harness functions and pre-built
    Xen 4.19.6-6 `xen-syms` + C `xenstored` ELF binaries.
  - Cleans up all temporary compiler artifacts in /tmp/pc_lane04_*.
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
C_SRC = TESTS_DIR / "test_pc_11327_xen_and_xenstored.c"

XEN_SYMS = Path("/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms")
XENSTORED_BIN = Path("/srv/qubes-lab/runs/live-cow-xen-kernel/f41-xenstored/xenstored")


def run_cmd(cmd, env=None, check=True):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    merged_env = os.environ.copy()
    if env:
        merged_env.update(env)
    print(f"\n$ {' '.join(str(x) for x in cmd)}")
    proc = subprocess.run(
        [str(x) for x in cmd],
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        errors="replace",
        env=merged_env,
    )
    sys.stdout.write(proc.stdout)
    if check and proc.returncode != 0:
        raise RuntimeError(f"Command failed (rc={proc.returncode}): {' '.join(str(x) for x in cmd)}")
    return proc


def verify_compiler_matrix(cc: str, tmpdir: Path):
    print(f"\n======================================================================")
    print(f"COMPILER SUITE: {cc}")
    print(f"======================================================================")
    base_flags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror"]
    san_flags = ["-fsanitize=address,undefined"]

    pre_pc = tmpdir / f"{cc}_pre_pcguard"
    post_pc = tmpdir / f"{cc}_post_pcguard"
    pre_san = tmpdir / f"{cc}_pre_asan"
    post_san = tmpdir / f"{cc}_post_asan"

    run_cmd([cc, *base_flags, C_SRC, "-o", pre_pc])
    run_cmd([cc, *base_flags, "-DFIX_APPLIED", C_SRC, "-o", post_pc])
    run_cmd([cc, *base_flags, *san_flags, C_SRC, "-o", pre_san])
    run_cmd([cc, *base_flags, *san_flags, "-DFIX_APPLIED", C_SRC, "-o", post_san])

    # 1. Pre-fix pc_guard run
    res_pre_pc = run_cmd([pre_pc])
    assert "SUMMARY PRE-FIX: 11/11 defects reproduced" in res_pre_pc.stdout
    for idx in range(1, 11):
        pat = rf"\[{idx:02d}:[^\]]+\].*canary_hits=0 msg_valid=[01] pc_unknown=[01] PC_CONTROLLED=(?:0|UNKNOWN)"
        assert re.search(pat, res_pre_pc.stdout), f"Expected PC_CONTROLLED=0 on Ring -1 subtest {idx:02d}"
    assert re.search(r"\[07:11327-07\] exit=139 sig=11 .* addr=0x1e pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0", res_pre_pc.stdout)
    for trap_idx in (3, 4, 5, 6, 8, 9):
        assert re.search(rf"\[{trap_idx:02d}:[^\]]+\] exit=132 sig=4 .* pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0", res_pre_pc.stdout)
    assert re.search(r"\[11:11327-xenstored\].*canary_hits=1 msg_valid=1 pc_unknown=0 PC_CONTROLLED=1", res_pre_pc.stdout)
    assert "qubes_r43_cross_boundary_PC_CONTROLLED=0 (libxl_0612_1003_0618_gate=1)" in res_pre_pc.stdout

    # 2. Post-fix pc_guard run
    res_post_pc = run_cmd([post_pc])
    assert "SUMMARY POST-FIX: 11/11 subtests clean, post_failures=0" in res_post_pc.stdout
    assert len(re.findall(r"POST-FIX PASS: exit=0 canary_hits=0 PC_CONTROLLED=0 verified=1", res_post_pc.stdout)) == 11

    # 3. Pre-fix ASan + UBSan run
    res_pre_san = run_cmd(
        [pre_san],
        env={
            "ASAN_OPTIONS": "detect_leaks=0:halt_on_error=1:allow_user_segv_handler=1",
            "UBSAN_OPTIONS": "halt_on_error=1:print_stacktrace=1",
        },
    )
    assert "SUMMARY PRE-FIX: 11/11 defects reproduced" in res_pre_san.stdout
    assert "AddressSanitizer: heap-use-after-free" in res_pre_san.stdout
    assert "member access within null pointer of type 'struct xen_shared_iopage'" in res_pre_san.stdout

    # 4. Post-fix ASan + UBSan (forked pc_guard mode)
    res_post_san = run_cmd(
        [post_san],
        env={
            "ASAN_OPTIONS": "detect_leaks=1:halt_on_error=1:allow_user_segv_handler=1",
            "UBSAN_OPTIONS": "halt_on_error=1:print_stacktrace=1",
        },
    )
    assert "SUMMARY POST-FIX: 11/11 subtests clean, post_failures=0" in res_post_san.stdout
    assert "ERROR: AddressSanitizer" not in res_post_san.stdout
    assert "runtime error:" not in res_post_san.stdout

    # 5. Post-fix ASan + UBSan + LSan (--direct in-process leak detection)
    res_post_direct = run_cmd(
        [post_san, "--direct"],
        env={
            "ASAN_OPTIONS": "detect_leaks=1:halt_on_error=1",
            "UBSAN_OPTIONS": "halt_on_error=1:print_stacktrace=1",
        },
    )
    assert "SUMMARY POST-FIX: 11/11 subtests clean, post_failures=0" in res_post_direct.stdout
    assert "ERROR: LeakSanitizer" not in res_post_direct.stdout
    assert "ERROR: AddressSanitizer" not in res_post_direct.stdout
    assert "runtime error:" not in res_post_direct.stdout

    # 6. ELF CFG check on compiled post-fix Xen Ring -1 model functions
    if ELF_CFG_CHECK.is_file() and cc == "gcc":
        xen_model_fns = [
            "xen_replace_grant_p2m_mapping",
            "xen_write_time_guest_area",
            "xen_force_update_vcpu_system_time",
            "xen_compat_memory_op_increase_rsrv",
            "xen_arch_domain_soft_reset",
            "xen_pv_emulate_sw_interrupt",
            "xen_ioreq_server_set_state",
            "xen_ioreq_send",
            "xen_p2m_entry_modify",
            "xen_p2m_pod_zero_check_superpage",
            "xen_get_paged_frame",
            "xen_guest_physmap_add_page_pv",
        ]
        cfg_cmd = [sys.executable, ELF_CFG_CHECK, post_pc, "--assert-zero-indirect-calls"]
        for fn in xen_model_fns:
            cfg_cmd.extend(["--fn", fn])
        run_cmd(cfg_cmd)


def verify_prebuilt_elfs():
    if not ELF_CFG_CHECK.is_file():
        print("WARN: common/elf_cfg_check.py not found; skipping prebuilt ELF checks")
        return

    if XEN_SYMS.is_file():
        print("\n======================================================================")
        print(f"STATIC ELF CFG AUDIT: {XEN_SYMS}")
        print("======================================================================")
        zero_icall_xen_fns = [
            "replace_grant_p2m_mapping",
            "update_vcpu_system_time",
            "force_update_vcpu_system_time",
            "__update_vcpu_system_time",
            "update_secondary_system_time",
            "compat_memory_op",
            "arch_domain_soft_reset",
            "pv_emulate_sw_interrupt",
            "ioreq_send",
            "ioreq_server_dm_op",
            "ept_set_entry",
            "p2m_pt_set_entry",
            "ept_free_entry",
            "p2m_free_entry",
            "get_paged_frame",
            "guest_physmap_add_page",
            "gnttab_transfer",
            "subpage_mmio_write_accept",
        ]
        cmd = [sys.executable, ELF_CFG_CHECK, XEN_SYMS, "--assert-zero-indirect-calls"]
        for fn in zero_icall_xen_fns:
            cmd.extend(["--fn", fn])
        run_cmd(cmd)

        # Also inspect ops-vtable functions in xen-syms (p2m->get_entry & x86_emulate_ops)
        ops_xen_fns = [
            "p2m_pod_zero_check",
            "p2m_pod_zero_check_superpage",
            "x86emul_decode",
            "map_guest_area",
        ]
        cmd_ops = [sys.executable, ELF_CFG_CHECK, XEN_SYMS]
        for fn in ops_xen_fns:
            cmd_ops.extend(["--fn", fn])
        run_cmd(cmd_ops)

    if XENSTORED_BIN.is_file():
        print("\n======================================================================")
        print(f"STATIC ELF CFG AUDIT: {XENSTORED_BIN}")
        print("======================================================================")
        zero_icall_xs_fns = [
            "do_reset_watches",
            "domain_deinit",
            "check_domains",
            "ignore_connection",
            "do_introduce",
            "do_set_target",
            "do_release",
            "destroy_conn",
            "conn_free_target",
            "perm_for_conn",
            "conn_delete_all_watches",
            "conn_delete_all_transactions",
            "talloc_unlink",
            "talloc_set_destructor",
        ]
        cmd_xs = [sys.executable, ELF_CFG_CHECK, XENSTORED_BIN, "--assert-zero-indirect-calls"]
        for fn in zero_icall_xs_fns:
            cmd_xs.extend(["--fn", fn])
        run_cmd(cmd_xs)

        # Verify destroy_domain's sole indirect call is `call *xprintf(%rip)` (logger hook, not talloc heap)
        res_dd = run_cmd([sys.executable, ELF_CFG_CHECK, XENSTORED_BIN, "--fn", "destroy_domain", "--json"])
        dd_icalls = json.loads(res_dd.stdout)["functions"]["destroy_domain"]["dynamic_indirect_calls"]
        assert len(dd_icalls) == 1 and "<xprintf>" in dd_icalls[0]["operands"], dd_icalls

        # Verify talloc_free has exactly the 1 talloc_destructor_t indirect call (`call *%rbp`)
        res_tf = run_cmd([sys.executable, ELF_CFG_CHECK, XENSTORED_BIN, "--fn", "talloc_free"])
        assert "dyn_indirect_calls=1" in res_tf.stdout


def main():
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--require-lab", action="store_true")
    args = ap.parse_args()
    if args.require_lab:
        for req in (XEN_SYMS, XENSTORED_BIN):
            if not Path(req).is_file():
                raise FileNotFoundError(f"--require-lab: missing {req}")
    compilers = [c for c in ("gcc", "clang") if shutil.which(c)]
    if not compilers:
        print("ERROR: neither gcc nor clang found in PATH", file=sys.stderr)
        return 2

    with tempfile.TemporaryDirectory(prefix="pc_lane04_") as td:
        tmpdir = Path(td)
        for cc in compilers:
            verify_compiler_matrix(cc, tmpdir)

    verify_prebuilt_elfs()

    print("\n======================================================================")
    print("LANE 04 ALL CHECKS PASSED: 11/11 PRE-FIX REPRODUCED -> 11/11 POST-FIX")
    print("CLEAN (exit=0, 0 ASan/UBSan/LSan errors, canary_hits=0, PC_CONTROLLED=0)")
    print("======================================================================")
    return 0


if __name__ == "__main__":
    sys.exit(main())
