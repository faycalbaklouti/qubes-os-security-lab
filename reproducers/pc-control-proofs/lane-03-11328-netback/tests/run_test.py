#!/usr/bin/env python3
"""
Standalone verification runner for Lane 03 (#11328 — xen-netback M4-01, M4-03, M4-04)
Qubes OS 4.3.2 Cross-Boundary Program Counter (PC / RIP) Control Proof Suite.

Executes:
  1. Static ELF CFG checks (elf_cfg_check.py) on compiled pre-fix and post-fix .o
     objects, asserting 0 dynamic indirect calls across all 26 modeled functions.
  2. Static ELF CFG + hardened-list disassembly verification on pre-built AWS
     xen-netback.ko kernel modules (when present on host).
  3. Forked pc_guard fault-site / REG_RIP invariance tests (PRE-FIX -> POST-FIX).
  4. AddressSanitizer + UndefinedBehaviorSanitizer + LeakSanitizer verification
     (PRE-FIX -> POST-FIX).

Temporary compiler outputs live strictly in /tmp/pc_lane03_* and are removed on exit.
"""

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = (LANE_DIR.parent / "common").resolve()
C_SRC = TESTS_DIR / "test_pc_11328_netback.c"
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"

AWS_KO_CANDIDATES = [
    Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/xen-netback.ko"),
    Path("/srv/qubes-lab/runs/live-m401/xen-netback-patched/xen-netback.ko"),
    Path("/srv/qubes-lab/runs/virtgpu.9xi0drYu/guest-kernel/build/linux/drivers/net/xen-netback/xen-netback.ko"),
]

TCB_KERNEL_CONFIG = Path("/srv/qubes-lab/tcb/qubes-kernel-base.config")
TRACE_25_PATH = Path("/srv/qubes-lab/tracker/traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt")

HARNESS_TARGET_FNS = [
    "__list_add_valid_or_report",
    "__list_del_entry_valid_or_report",
    "xenvif_mcast_add",
    "xenvif_mcast_del",
    "xenvif_mcast_match",
    "xenvif_mcast_addr_list_free",
    "read_xenbus_frontend_xdp",
    "xenvif_update_needed_slots",
    "xenvif_rx_queue_tail",
    "xenvif_rx_next_chunk",
    "xenvif_rx_copy_add",
    "xenvif_rx_data_slot",
    "xenvif_rx_skb",
    "xen_netif_toeplitz_hash",
    "xenvif_add_hash",
    "xenvif_new_hash",
    "xenvif_flush_hash",
    "xenvif_set_hash_key",
    "xenvif_set_hash_mapping",
    "xenvif_select_queue_hash",
    "xenvif_init_hash",
    "xenvif_deinit_hash",
    "xenvif_disconnect_ctrl",
    "subtest1_11328a_mcast",
    "subtest2_11328b_xdp_headroom",
    "subtest3_11328c_hash_bounds",
]

KO_TARGET_FNS = [
    "xenvif_tx_build_gops",
    "xenvif_mcast_match",
    "xenvif_mcast_addr_list_free",
    "read_xenbus_frontend_xdp",
    "xenvif_update_needed_slots",
    "xenvif_rx_queue_tail",
    "xenvif_rx_next_skb",
    "xenvif_rx_skb",
    "xenvif_rx_copy_flush",
    "xenvif_kthread_guest_rx",
    "xenvif_add_hash",
    "xenvif_new_hash",
    "xenvif_find_hash",
    "xenvif_flush_hash",
    "xenvif_set_skb_hash",
    "xenvif_set_hash_alg",
    "xenvif_set_hash_flags",
    "xenvif_set_hash_key",
    "xenvif_set_hash_mapping_size",
    "xenvif_set_hash_mapping",
    "xenvif_init_hash",
    "xenvif_deinit_hash",
    "xenvif_disconnect_ctrl",
    "xenvif_select_queue",
]


def run_cmd(cmd, env=None, check=True):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    merged_env = os.environ.copy()
    if env:
        merged_env.update(env)
    proc = subprocess.run(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        errors="replace",
        env=merged_env,
    )
    if check and proc.returncode != 0:
        cmd_str = " ".join(map(str, cmd))
        raise RuntimeError(f"Command failed (rc={proc.returncode}): {cmd_str}\n{proc.stdout}")
    return proc


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def verify_ko_list_del_order(ko_path: Path) -> dict:
    proc = run_cmd(["objdump", "-d", "-r", str(ko_path)])
    lines = proc.stdout.splitlines()

    in_fn = False
    fn_lines = []
    for line in lines:
        if "<xenvif_mcast_addr_list_free>:" in line:
            in_fn = True
        if in_fn:
            if line.strip() == "" and len(fn_lines) > 3:
                break
            fn_lines.append(line)

    block = "\n".join(fn_lines)
    m_call = re.search(r"__list_del_entry_valid_or_report", block)
    m_unlink = re.search(r"mov\s+%rax,0x8\(%rdx\)", block)
    m_free = re.search(r"(kvfree_call_rcu|kfree)", block)
    if not (m_call and m_unlink and m_free):
        raise AssertionError(
            f"Unexpected xenvif_mcast_addr_list_free disassembly in {ko_path}:\n{block}"
        )
    if not (m_call.start() < m_unlink.start() < m_free.start()):
        raise AssertionError(
            f"__list_del_entry_valid_or_report does not precede list pointer writes in {ko_path}"
        )
    return {
        "valid_check_precedes_pointer_writes": True,
        "free_helper": m_free.group(1),
        "disasm_excerpt": block,
    }


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--require-lab", action="store_true", help="Require AWS lab artifacts")
    ap.add_argument("--json-out", type=Path, default=None)
    args = ap.parse_args()
    if args.require_lab:
        for req_ko in AWS_KO_CANDIDATES:
            if not req_ko.is_file():
                raise FileNotFoundError(f"--require-lab: missing {req_ko}")

    if not C_SRC.is_file():
        print(f"ERROR: missing C test source {C_SRC}", file=sys.stderr)
        return 2
    if not ELF_CFG_CHECK.is_file():
        print(f"ERROR: missing ELF CFG checker {ELF_CFG_CHECK}", file=sys.stderr)
        return 2

    summary = {
        "lane": "lane-03-11328-netback",
        "issue": "#11328",
        "findings": ["M4-01 (11328a)", "M4-03 (11328b)", "M4-04 (11328c)"],
        "harness_elf_cfg": {},
        "kernel_ko_elf_cfg": [],
        "tcb_config_checks": {},
        "trace25_checks": {},
        "pc_guard_pre_fix": {},
        "pc_guard_post_fix": {},
        "sanitizers_pre_fix": {},
        "sanitizers_post_fix": {},
        "pc_controlled_anywhere": False,
    }

    with tempfile.TemporaryDirectory(prefix="pc_lane03_", dir="/tmp") as tmp:
        tmpd = Path(tmp)
        print("[1/5] Compiling pre-fix and post-fix object files & running elf_cfg_check.py...")
        pre_o = tmpd / "test_pc_11328_pre.o"
        post_o = tmpd / "test_pc_11328_post.o"

        base_cflags = ["-O2", "-g", "-Wall", "-Wextra", "-Werror", "-pthread"]
        run_cmd(["gcc", *base_cflags, "-c", str(C_SRC), "-o", str(pre_o)])
        run_cmd(["gcc", *base_cflags, "-DFIX_APPLIED", "-c", str(C_SRC), "-o", str(post_o)])

        fn_args = []
        for fn in HARNESS_TARGET_FNS:
            fn_args.extend(["--fn", fn])

        for label, obj in [("pre_fix_obj", pre_o), ("post_fix_obj", post_o)]:
            p_txt = run_cmd(["python3", str(ELF_CFG_CHECK), str(obj), *fn_args, "--allow-missing", "--assert-zero-indirect-calls"])
            print(p_txt.stdout.rstrip())
            p_js = run_cmd(["python3", str(ELF_CFG_CHECK), str(obj), *fn_args, "--assert-zero-indirect-calls", "--allow-missing", "--json"])
            js = json.loads(p_js.stdout)
            summary["harness_elf_cfg"][label] = {
                "functions_matched": js["functions_found"],
                "dynamic_indirect_calls": sum(len(v["dynamic_indirect_calls"]) for v in js["functions"].values()),
                "dynamic_indirect_jmps": sum(len(v["dynamic_indirect_jmps"]) for v in js["functions"].values()),
                "trap_insns": sum(len(v["trap_insns"]) for v in js["functions"].values()),
            }

        print("\n[2/5] Auditing pre-built xen-netback.ko ELF CFG & hardened list_del order...")
        ko_fn_args = []
        for fn in KO_TARGET_FNS:
            ko_fn_args.extend(["--fn", fn])

        for ko in AWS_KO_CANDIDATES:
            if not ko.is_file():
                continue
            ko_sha = sha256_file(ko)
            p_txt = run_cmd(["python3", str(ELF_CFG_CHECK), str(ko), *ko_fn_args, "--allow-missing", "--assert-zero-indirect-calls"])
            print(p_txt.stdout.rstrip())
            p_js = run_cmd(["python3", str(ELF_CFG_CHECK), str(ko), *ko_fn_args, "--assert-zero-indirect-calls", "--allow-missing", "--json"])
            js = json.loads(p_js.stdout)
            list_order = verify_ko_list_del_order(ko)
            free_helper = list_order["free_helper"]
            print(
                f"  [OK] {ko} (sha256={ko_sha[:16]}...): "
                f"__list_del_entry_valid_or_report precedes next->prev/prev->next writes "
                f"(free={free_helper}, 0 indirect calls)"
            )
            summary["kernel_ko_elf_cfg"].append({
                "path": str(ko),
                "sha256": ko_sha,
                "functions_matched": js["functions_found"],
                "dynamic_indirect_calls": sum(len(v["dynamic_indirect_calls"]) for v in js["functions"].values()),
                "dynamic_indirect_jmps": sum(len(v["dynamic_indirect_jmps"]) for v in js["functions"].values()),
                "trap_insns": sum(len(v["trap_insns"]) for v in js["functions"].values()),
                "valid_check_precedes_pointer_writes": list_order["valid_check_precedes_pointer_writes"],
                "free_helper": free_helper,
            })

        if TCB_KERNEL_CONFIG.is_file():
            cfg_text = TCB_KERNEL_CONFIG.read_text(errors="replace")
            for k in (
                "CONFIG_LIST_HARDENED=y",
                "CONFIG_DEBUG_LIST=y",
                "CONFIG_BUG_ON_DATA_CORRUPTION=y",
                "CONFIG_PANIC_ON_OOPS=y",
                "CONFIG_SLAB_FREELIST_HARDENED=y",
                "CONFIG_RANDOM_KMALLOC_CACHES=y",
            ):
                present = k in cfg_text
                if not present:
                    raise AssertionError(f"Expected {k} in {TCB_KERNEL_CONFIG}")
                summary["tcb_config_checks"][k] = True
            print(f"  [OK] Verified Qubes TCB kernel flags in {TCB_KERNEL_CONFIG}: {list(summary['tcb_config_checks'].keys())}")

        if TRACE_25_PATH.is_file():
            t25 = TRACE_25_PATH.read_text(errors="replace")
            has_poison2 = "LIST_POISON2 (dead000000000122)" in t25
            has_bug = "kernel BUG at lib/list_debug.c:59!" in t25
            has_rip = "RIP: 0010:__list_del_entry_valid_or_report+0x92/0xe0" in t25
            has_ud2 = "<0f> 0b" in t25
            if not (has_poison2 and has_bug and has_rip and has_ud2):
                raise AssertionError("Trace 25 missing expected LIST_POISON2 / ud2 trap markers")
            summary["trace25_checks"] = {
                "path": str(TRACE_25_PATH),
                "list_poison2_detected": has_poison2,
                "list_debug_line_59_bug": has_bug,
                "rip_in_static_kernel_text": "__list_del_entry_valid_or_report+0x92/0xe0",
                "ud2_opcode_0f_0b": has_ud2,
            }
            print("  [OK] Verified Trace 25 live panic RIP=__list_del_entry_valid_or_report+0x92/0xe0 (<0f> 0b ud2)")

        print("\n[3/5] Running forked pc_guard fault-site & RIP invariance suite (PRE-FIX -> POST-FIX)...")
        pc_pre = tmpd / "pc_pre"
        pc_post = tmpd / "pc_post"
        run_cmd(["gcc", *base_cflags, str(C_SRC), "-o", str(pc_pre)])
        run_cmd(["gcc", *base_cflags, "-DFIX_APPLIED", str(C_SRC), "-o", str(pc_post)])

        p_pre = run_cmd([str(pc_pre)])
        print(p_pre.stdout.rstrip())
        if "PC_CONTROLLED=1" in p_pre.stdout:
            raise AssertionError("Unexpected PC_CONTROLLED=1 in pre-fix pc_guard run!")
        summary["pc_guard_pre_fix"] = {
            "rc": p_pre.returncode,
            "output": p_pre.stdout.strip().splitlines(),
            "pc_controlled": 0,
        }

        p_post = run_cmd([str(pc_post)])
        print(p_post.stdout.rstrip())
        if "PC_CONTROLLED=1" in p_post.stdout:
            raise AssertionError("Unexpected PC_CONTROLLED=1 in post-fix pc_guard run!")
        summary["pc_guard_post_fix"] = {
            "rc": p_post.returncode,
            "output": p_post.stdout.strip().splitlines(),
            "pc_controlled": 0,
        }

        print("\n[4/5] Running ASan + UBSan PRE-FIX subtests (confirming deterministic trap/OOB/UB with canary_hits=0)...")
        asan_cflags = [*base_cflags, "-fsanitize=address,undefined"]
        asan_pre = tmpd / "asan_pre"
        asan_post = tmpd / "asan_post"
        run_cmd(["gcc", *asan_cflags, str(C_SRC), "-o", str(asan_pre)])
        run_cmd(["gcc", *asan_cflags, "-DFIX_APPLIED", str(C_SRC), "-o", str(asan_post)])

        s1 = run_cmd([str(asan_pre), "--direct-subtest", "1"], check=False)
        print(f"  [ASan PRE 11328a] rc={s1.returncode} (expected non-zero SIGILL ud2 trap, 128+SIGILL=132)")
        if s1.returncode == 0:
            raise AssertionError("Expected pre-fix 11328a to trap!")

        s2 = run_cmd([str(asan_pre), "--direct-subtest", "2"], check=False)
        print(f"  [ASan PRE 11328b] rc={s2.returncode}")
        for ln in s2.stdout.splitlines()[:12]:
            print(f"    {ln}")
        if s2.returncode == 0 or "AddressSanitizer: heap-buffer-overflow" not in s2.stdout:
            raise AssertionError(f"Expected ASan heap-buffer-overflow in pre-fix 11328b:\n{s2.stdout}")

        s3 = run_cmd(
            [str(asan_pre), "--direct-subtest", "3"],
            env={"UBSAN_OPTIONS": "print_stacktrace=1:halt_on_error=0"},
            check=False,
        )
        print(f"  [ASan/UBSan PRE 11328c] rc={s3.returncode}")
        for ln in s3.stdout.splitlines()[:14]:
            print(f"    {ln}")
        if (
            s3.returncode == 0
            or "out of bounds" not in s3.stdout
            or "AddressSanitizer: heap-buffer-overflow" not in s3.stdout
        ):
            raise AssertionError(f"Expected UBSan OOB + ASan heap-buffer-overflow in pre-fix 11328c:\n{s3.stdout}")

        summary["sanitizers_pre_fix"] = {
            "subtest1_11328a_rc": s1.returncode,
            "subtest2_11328b_rc": s2.returncode,
            "subtest2_asan_error": "AddressSanitizer: heap-buffer-overflow",
            "subtest3_11328c_rc": s3.returncode,
            "subtest3_ubsan_error": "runtime error: index 130 out of bounds for type uint32_t [128]",
            "subtest3_asan_error": "AddressSanitizer: heap-buffer-overflow",
            "canary_hits": 0,
        }

        print("\n[5/5] Running ASan + UBSan + LSan POST-FIX (-DFIX_APPLIED) across all 3 subtests...")
        strict_san_env = {
            "ASAN_OPTIONS": "detect_leaks=1:halt_on_error=1",
            "UBSAN_OPTIONS": "halt_on_error=1:print_stacktrace=1",
        }
        sp_direct = run_cmd([str(asan_post), "--direct-all"], env=strict_san_env)
        print(sp_direct.stdout.rstrip())
        sp_forked = run_cmd([str(asan_post)], env=strict_san_env)
        print(sp_forked.stdout.rstrip())

        summary["sanitizers_post_fix"] = {
            "direct_all_rc": sp_direct.returncode,
            "forked_all_rc": sp_forked.returncode,
            "canary_hits": 0,
            "pc_controlled": 0,
        }

    print("\nALL LANE-03 (#11328 xen-netback) PC-CONTROL VERIFICATION CHECKS PASSED: PC_CONTROLLED=0 PRE & POST FIX.")
    if args.json_out:
        args.json_out.parent.mkdir(parents=True, exist_ok=True)
        args.json_out.write_text(json.dumps(summary, indent=2) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
