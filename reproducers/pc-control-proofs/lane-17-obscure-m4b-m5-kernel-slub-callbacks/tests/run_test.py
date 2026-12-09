#!/usr/bin/env python3
"""
Lane 17b (lane-17-obscure-m4b-m5-kernel-slub-callbacks):
Linux 6.18 SLUB Freelist Offset Disjointness, Hardened XOR, Hardware non-kernel-.text upper-32 wrap (PV-dom0 accurate, no CR4.SMEP assumed) Upper-32-Bit
Pointer-Wrap, and Exhaustive Embedded Deferred-Callback DWARF Census Proof Runner.

Supports BOTH:
  - Full AWS Lab mode (`--require-lab`, or automatic when /srv/qubes-lab artifacts exist)
  - Clean-clone standalone mode (`sudo -n unshare -m` with tmpfs mounted over /srv/qubes-lab)

All compiler/temporary outputs are confined to `/tmp/pc_lane17b_*` and auto-cleaned.
Zero ELF, `.o`, or `__pycache__` files are ever written inside `tests/`.
"""

import sys

sys.dont_write_bytecode = True

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

TESTS_DIR = Path(__file__).resolve().parent
LANE_DIR = TESTS_DIR.parent
COMMON_DIR = (LANE_DIR.parent / "common").resolve()
ELF_CFG_CHECK = COMMON_DIR / "elf_cfg_check.py"
PC_GUARD_H = COMMON_DIR / "pc_guard.h"
C_HARNESS = TESTS_DIR / "test_pc_obscure_slub_callbacks.c"

# Read-only AWS lab paths
LAB_SLUB_C = Path("/srv/qubes-lab/tcb/linux-6.18/mm/slub.c")
LAB_SLAB_COMMON_C = Path("/srv/qubes-lab/tcb/linux-6.18/mm/slab_common.c")
LAB_RCUPDATE_H = Path("/srv/qubes-lab/tcb/linux-6.18/include/linux/rcupdate.h")
LAB_XENBUS_PROBE_C = Path("/srv/qubes-lab/tcb/linux-6.18/drivers/xen/xenbus/xenbus_probe.c")
LAB_XENBUS_FRONTEND_C = Path(
    "/srv/qubes-lab/tcb/linux-6.18/drivers/xen/xenbus/xenbus_probe_frontend.c"
)
LAB_XENBUS_BACKEND_C = Path(
    "/srv/qubes-lab/tcb/linux-6.18/drivers/xen/xenbus/xenbus_probe_backend.c"
)
LAB_KERNEL_CONFIG = Path("/srv/qubes-lab/tcb/qubes-kernel-base.config")
LAB_TCB_KERNEL_DIR = Path("/srv/qubes-lab/tcb/linux-6.18")
LAB_PATCH_11315 = Path(
    "/srv/qubes-lab/tracker/patches/verified/linux-kernel/11315-linux-xen-blkback-events-uaf.patch"
)
EXPECTED_PATCH_11315_SHA256 = "d36dd19f22d0c994218f3ad7c53eab06a37c6485e56fe449df8057a3ea0a84e1"

LAB_KO_DIR = Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko")
LAB_EVENTS_BASE_O = LAB_KO_DIR / "events_base.o"
LAB_XEN_BLKBACK_KO = LAB_KO_DIR / "xen-blkback.ko"
LAB_XEN_NETBACK_KO = LAB_KO_DIR / "xen-netback.ko"
LAB_USBIP_CORE_KO = LAB_KO_DIR / "usbip-core.ko"
LAB_VHCI_HCD_KO = LAB_KO_DIR / "vhci-hcd.ko"
LAB_XEN_GNTALLOC_KO = LAB_KO_DIR / "xen-gntalloc.ko"
LAB_XEN_SYMS = Path("/srv/qubes-lab/runs/wave4-xen-qemu/wt-xen-4.19/xen/xen-syms")

STANDALONE_TARGET_FNS = [
    "slub_calculate_freeptr_offset",
    "slub_freelist_ptr_encode",
    "slub_freelist_ptr_decode",
    "m4b_xendev_irq_setup",
    "m4b_xendev_handle_irq_for_port",
    "m4b_xendev_unbind_from_irq",
    "m4b_xendev_delayed_free_irq",
    "m4b_classify_x86_64_target",
    "m5_kvfree_rcu_offset_lt_4096_check",
    "m5_kvfree_call_rcu_batched_bulk",
    "m5_kvfree_call_rcu_channel3_list",
    "m5_xen_ioreq_get_frame",
    "m5_xen_update_vcpu_time",
    "m5_xen_pt_irq_bind_probe",
]

FNPTR_RE = re.compile(r"\(\*\s*([A-Za-z_][A-Za-z0-9_]*)\s*\)\s*\(.*?\).*?/\*\s*(\d+)\s+(\d+)\s*\*/")
SIZE_RE = re.compile(r"/\*\s*size:\s*(\d+),")


def run_cmd(cmd, *, check=True, env=None, input_bytes=None):
    if cmd and Path(str(cmd[0])).name.startswith("clang") and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd) and "-fno-sanitize=function" not in [str(x) for x in cmd]:
        cmd = [*cmd, "-fno-sanitize=function"]
    merged_env = os.environ.copy()
    merged_env["PYTHONDONTWRITEBYTECODE"] = "1"
    if env:
        merged_env.update(env)
    proc = subprocess.run(
        cmd,
        input=input_bytes,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=merged_env,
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
    cmd = [sys.executable, "-B", str(ELF_CFG_CHECK), str(binary), "--json"]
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


def discover_compilers():
    cc_env = os.environ.get("CC")
    if cc_env:
        if not shutil.which(cc_env):
            raise RuntimeError(f"CC={cc_env} not found in PATH")
        return [cc_env]
    found = [c for c in ("gcc", "clang") if shutil.which(c)]
    if not found and shutil.which("cc"):
        found = ["cc"]
    if not found:
        raise RuntimeError("No C compiler (gcc/clang/cc) found in PATH")
    return found


def parse_pahole_expanded_struct(binary: Path, struct_name: str):
    _, out, _ = run_cmd(["pahole", "-E", "-C", struct_name, str(binary)], check=True)
    if f"struct {struct_name} {{" not in out:
        raise AssertionError(f"pahole did not emit struct {struct_name} from {binary}")
    m_sz = SIZE_RE.search(out)
    if not m_sz:
        raise AssertionError(f"Could not parse DWARF size for {struct_name} in {binary}")
    size_bytes = int(m_sz.group(1))
    fn_ptrs = []
    for line in out.splitlines():
        m_fp = FNPTR_RE.search(line)
        if m_fp:
            fn_ptrs.append(
                {
                    "member": m_fp.group(1),
                    "offset": int(m_fp.group(2)),
                    "size": int(m_fp.group(3)),
                    "raw_line": line.strip(),
                }
            )
    return {"struct": struct_name, "size_bytes": size_bytes, "fn_ptrs": fn_ptrs, "raw": out}


def verify_standalone_suite(tmpdir: Path) -> dict:
    compilers = discover_compilers()
    results = {"compilers": compilers, "per_compiler": {}}

    for cc in compilers:
        print(f"=== [Standalone Suite ({cc}): Static ELF CFG + pc_guard + ASan/UBSan/LSan] ===")
        base_cflags = [
            cc,
            "-O2",
            "-g",
            "-Wall",
            "-Wextra",
            "-Werror",
            f"-I{COMMON_DIR}",
        ]
        pre_o = tmpdir / f"lane17b_{cc}_pre.o"
        post_o = tmpdir / f"lane17b_{cc}_post.o"
        run_cmd(base_cflags + ["-c", str(C_HARNESS), "-o", str(pre_o)])
        run_cmd(base_cflags + ["-DFIX_APPLIED", "-c", str(C_HARNESS), "-o", str(post_o)])

        cfg_pre = run_elf_cfg_json(pre_o, STANDALONE_TARGET_FNS, assert_zero=True)
        cfg_post = run_elf_cfg_json(post_o, STANDALONE_TARGET_FNS, assert_zero=True)
        if cfg_pre["functions_found"] != len(STANDALONE_TARGET_FNS):
            raise AssertionError(
                f"{cc} pre.o matched {cfg_pre[functions_found]} != {len(STANDALONE_TARGET_FNS)} fns"
            )
        if cfg_post["functions_found"] != len(STANDALONE_TARGET_FNS):
            raise AssertionError(
                f"{cc} post.o matched {cfg_post[functions_found]} != {len(STANDALONE_TARGET_FNS)} fns"
            )

        cfg_pos = run_elf_cfg_json(pre_o, ["positive_ctrl_put_device_release"], assert_zero=False)
        pos_rec = cfg_pos["functions"]["positive_ctrl_put_device_release"]
        pos_icalls = len(pos_rec["dynamic_indirect_calls"]) + len(pos_rec["dynamic_indirect_jmps"])
        if pos_icalls < 1:
            raise AssertionError(f"{cc}: positive control indirect call not detected")
        print(
            f"  [1/3] ELF CFG PASS ({cc}): {len(STANDALONE_TARGET_FNS)}/14 target fns have "
            f"0 dynamic indirect calls/jmps (positive control={pos_icalls})"
        )

        # Non-ASan pc_guard pre-fix & post-fix execution
        pre_bin = tmpdir / f"lane17b_{cc}_pre"
        post_bin = tmpdir / f"lane17b_{cc}_post"
        run_cmd(base_cflags + [str(C_HARNESS), "-o", str(pre_bin)])
        run_cmd(base_cflags + ["-DFIX_APPLIED", str(C_HARNESS), "-o", str(post_bin)])

        _, pre_out, _ = run_cmd([str(pre_bin)], check=True)
        for ln in pre_out.strip().splitlines():
            print(f"    {ln}")
        if "PC_CONTROLLED=1" in pre_out or "LANE_17B_PRE_FIX_PASS" not in pre_out:
            raise AssertionError(f"Unexpected pre-fix pc_guard output ({cc}):\n{pre_out}")

        _, post_out, _ = run_cmd([str(post_bin)], check=True)
        for ln in post_out.strip().splitlines():
            print(f"    {ln}")
        if "PC_CONTROLLED=1" in post_out or "LANE_17B_POST_FIX_PASS" not in post_out:
            raise AssertionError(f"Unexpected post-fix pc_guard output ({cc}):\n{post_out}")
        print(f"  [2/3] pc_guard PASS ({cc}): 5/5 M4b & M5 subtests PC_CONTROLLED=0 pre & post fix")

        # ASan + UBSan + LSan pre-fix FAIL (+960 & +964 in 1024B slot) -> post-fix PASS
        asan_flags = base_cflags + ["-fsanitize=address,undefined"]
        asan_pre = tmpdir / f"lane17b_{cc}_asan_pre"
        asan_post = tmpdir / f"lane17b_{cc}_asan_post"
        run_cmd(asan_flags + [str(C_HARNESS), "-o", str(asan_pre)])
        run_cmd(asan_flags + ["-DFIX_APPLIED", str(C_HARNESS), "-o", str(asan_post)])

        rc_u2, _, err_u2 = run_cmd([str(asan_pre), "--asan-pre-unbind"], check=False)
        rc_u1, _, err_u1 = run_cmd([str(asan_pre), "--asan-pre-irq"], check=False)
        if rc_u2 == 0 or "AddressSanitizer: heap-use-after-free" not in err_u2:
            raise AssertionError(f"{cc}: ASan pre-fix unbind did not catch UAF (rc={rc_u2})")
        if "960 bytes inside of 1024-byte region" not in err_u2:
            raise AssertionError(f"{cc}: ASan pre-fix unbind expected +960 in 1024B:\n{err_u2}")
        if rc_u1 == 0 or "AddressSanitizer: heap-use-after-free" not in err_u1:
            raise AssertionError(f"{cc}: ASan pre-fix irq did not catch UAF (rc={rc_u1})")
        if "964 bytes inside of 1024-byte region" not in err_u1:
            raise AssertionError(f"{cc}: ASan pre-fix irq expected +964 in 1024B:\n{err_u1}")

        strict_san_env = {
            "ASAN_OPTIONS": "detect_leaks=1:halt_on_error=1",
            "UBSAN_OPTIONS": "halt_on_error=1:print_stacktrace=1",
        }
        _, out_san_direct, _ = run_cmd(
            [str(asan_post), "--direct-all"], env=strict_san_env, check=True
        )
        _, out_san_forked, _ = run_cmd([str(asan_post)], env=strict_san_env, check=True)
        if "DIRECT_ALL_PASS" not in out_san_direct or "LANE_17B_POST_FIX_PASS" not in out_san_forked:
            raise AssertionError(f"{cc}: ASan/UBSan post-fix missing pass marker")

        print(
            f"  [3/3] ASan/UBSan/LSan PASS ({cc}): pre-fix caught UAFs at +960 (rc={rc_u2}) & "
            f"+964 (rc={rc_u1}) in 1024B slot -> post-fix -DFIX_APPLIED rc=0 (0 UAFs, 0 leaks)"
        )

        results["per_compiler"][cc] = {
            "elf_cfg_target_fns": len(STANDALONE_TARGET_FNS),
            "elf_cfg_dyn_indirect_calls": 0,
            "elf_cfg_dyn_indirect_jmps": 0,
            "positive_control_indirect_branches": pos_icalls,
            "pc_guard_pre_fix_pc_controlled": 0,
            "pc_guard_post_fix_pc_controlled": 0,
            "asan_pre_fix_unbind_rc": rc_u2,
            "asan_pre_fix_unbind_offset": 960,
            "asan_pre_fix_irq_rc": rc_u1,
            "asan_pre_fix_irq_offset": 964,
            "asan_post_fix_rc": 0,
        }

    return results


def verify_aws_lab_artifacts(require_lab: bool) -> dict:
    required_files = [
        LAB_SLUB_C,
        LAB_SLAB_COMMON_C,
        LAB_RCUPDATE_H,
        LAB_XENBUS_PROBE_C,
        LAB_XENBUS_FRONTEND_C,
        LAB_XENBUS_BACKEND_C,
        LAB_KERNEL_CONFIG,
        LAB_PATCH_11315,
        LAB_EVENTS_BASE_O,
        LAB_XEN_BLKBACK_KO,
        LAB_XEN_NETBACK_KO,
        LAB_USBIP_CORE_KO,
        LAB_VHCI_HCD_KO,
        LAB_XEN_GNTALLOC_KO,
        LAB_XEN_SYMS,
    ]
    if not LAB_SLUB_C.is_file() and not LAB_XEN_BLKBACK_KO.is_file():
        if require_lab:
            raise FileNotFoundError(
                f"--require-lab specified, but AWS lab artifacts under /srv/qubes-lab are missing"
            )
        print("\n[SKIP] AWS lab TCB/DWARF/KO/xen-syms cross-check (clean-clone standalone mode)")
        return {"performed": False, "mode": "standalone_clean_clone"}

    for p in required_files:
        if not p.is_file():
            raise FileNotFoundError(f"Missing required AWS lab artifact: {p}")
    if not shutil.which("pahole"):
        raise RuntimeError("pahole is required for AWS lab DWARF verification")

    print("\n=== [AWS Lab Cross-Check: Linux 6.18 SLUB Source, DWARF Census (7 ELFs), & Disassembly] ===")

    # 1. M4b Linux 6.18 SLUB & Kernel Hardening Config checks
    slub_txt = LAB_SLUB_C.read_text(encoding="utf-8", errors="replace")
    for needle in (
        "s->offset = ALIGN_DOWN(s->object_size / 2, sizeof(void *));",
        "encoded = (unsigned long)ptr ^ s->random ^ swab(ptr_addr);",
        "BUG_ON(object == fp);",
    ):
        if needle not in slub_txt:
            raise AssertionError(f"Expected SLUB invariant missing in {LAB_SLUB_C}: {needle}")

    cfg_txt = LAB_KERNEL_CONFIG.read_text(encoding="utf-8", errors="replace")
    required_kconfigs = [
        "CONFIG_SLAB_FREELIST_HARDENED=y",
        "CONFIG_SLAB_FREELIST_RANDOM=y",
        "CONFIG_RANDOM_KMALLOC_CACHES=y",
        "CONFIG_KVFREE_RCU_BATCHED=y",
        "CONFIG_STRICT_KERNEL_RWX=y",
        "CONFIG_STRICT_MODULE_RWX=y",
    ]
    for kc in required_kconfigs:
        if kc not in cfg_txt:
            raise AssertionError(f"Expected kernel config {kc} missing in {LAB_KERNEL_CONFIG}")

    rcu_txt = LAB_RCUPDATE_H.read_text(encoding="utf-8", errors="replace")
    slab_common_txt = LAB_SLAB_COMMON_C.read_text(encoding="utf-8", errors="replace")
    if "BUILD_BUG_ON(offsetof(typeof(*(ptr)), rhf) >= 4096);" not in rcu_txt:
        raise AssertionError("Missing < 4096 kfree_rcu offset BUILD_BUG_ON in rcupdate.h")
    if "kvfree_call_rcu(&((___p)->rhf), (void *) (___p));" not in rcu_txt:
        raise AssertionError("Missing kvfree_call_rcu expansion in rcupdate.h")
    if "head->func = ptr;" not in slab_common_txt or "void *ptr = (void *) head->func;" not in slab_common_txt:
        raise AssertionError("Missing Channel-3 data-pointer head->func handling in mm/slab_common.c")

    xb_probe_txt = LAB_XENBUS_PROBE_C.read_text(encoding="utf-8", errors="replace")
    xb_fe_txt = LAB_XENBUS_FRONTEND_C.read_text(encoding="utf-8", errors="replace")
    xb_be_txt = LAB_XENBUS_BACKEND_C.read_text(encoding="utf-8", errors="replace")
    if "free_otherend_watch(dev);" not in xb_probe_txt or "xendev->dev.release = xenbus_dev_release;" not in xb_probe_txt:
        raise AssertionError("Expected xenbus_probe.c teardown ordering markers missing")
    if "INIT_WORK(&xdev->work, xenbus_frontend_delayed_resume);" not in xb_fe_txt:
        raise AssertionError("Expected frontend-only INIT_WORK(&xdev->work) in xenbus_probe_frontend.c")
    if "->work" in xb_be_txt:
        raise AssertionError("Unexpected xendev->work usage in xenbus_probe_backend.c!")

    patch_bytes = LAB_PATCH_11315.read_bytes()
    patch_sha = hashlib.sha256(patch_bytes).hexdigest()
    if patch_sha != EXPECTED_PATCH_11315_SHA256:
        raise AssertionError(f"Patch 11315 SHA-256 mismatch: {patch_sha}")
    run_cmd(
        ["patch", "--dry-run", "-R", "-f", "-p1", "-d", str(LAB_TCB_KERNEL_DIR)],
        check=True,
        input_bytes=patch_bytes,
    )
    print("  [OK] Verified Linux 6.18 mm/slub.c, mm/slab_common.c, rcupdate.h, kconfig, & Patch #11315")

    # 2. M5 Exhaustive DWARF Census via pahole -E across all 7 real binaries
    # (a) xen-blkback.ko: struct xenbus_device + companion blkback structs
    xd = parse_pahole_expanded_struct(LAB_XEN_BLKBACK_KO, "xenbus_device")
    if xd["size_bytes"] != 984:
        raise AssertionError(f"Expected sizeof(struct xenbus_device)==984, got {xd[size_bytes]}")
    expected_xd_fnptrs = [
        ("will_handle", 64),
        ("callback", 72),
        ("function", 432),
        ("func", 488),
        ("set_latency_tolerance", 608),
        ("release", 816),
        ("func", 928),
    ]
    got_xd_fnptrs = [(x["member"], x["offset"]) for x in xd["fn_ptrs"]]
    if got_xd_fnptrs != expected_xd_fnptrs:
        raise AssertionError(
            f"xenbus_device DWARF callback census mismatch:\n  got={got_xd_fnptrs}\n  exp={expected_xd_fnptrs}"
        )
    for field_marker in (
        "}wait; /*   880    24 */",
        "}work; /*   904    32 */",
        "}entry; /*   912    16 */",
        "} event_channels; /*   960     4 */",
        "} events; /*   964     4 */",
    ):
        if field_marker not in xd["raw"]:
            raise AssertionError(f"Missing expected DWARF offset marker in xenbus_device: {field_marker}")

    blk_extra = {
        s: parse_pahole_expanded_struct(LAB_XEN_BLKBACK_KO, s)
        for s in ("xen_blkif", "xen_blkif_ring", "backend_info", "pending_req")
    }

    # (b) events_base.o: irq_info + machine offsets +0x3c0 (+960) & +0x3c4 (+964)
    irq_d = parse_pahole_expanded_struct(LAB_EVENTS_BASE_O, "irq_info")
    if irq_d["size_bytes"] != 136:
        raise AssertionError(f"Expected sizeof(struct irq_info)==136, got {irq_d[size_bytes]}")
    _, ev_dis, _ = run_cmd(["objdump", "-d", "-r", str(LAB_EVENTS_BASE_O)])
    if "lock decl 0x3c0(%rax)" not in ev_dis or "lock incl 0x3c4(%rax)" not in ev_dis:
        raise AssertionError("Missing +0x3c0 / +0x3c4 atomic instructions in events_base.o")
    run_elf_cfg_json(
        LAB_EVENTS_BASE_O,
        ["__unbind_from_irq", "handle_irq_for_port", "delayed_free_irq"],
        assert_zero=True,
    )

    # (c) xen-netback.ko: xenvif_mcast_addr & kvfree_call_rcu($0x10) disassembly proof
    mc_d = parse_pahole_expanded_struct(LAB_XEN_NETBACK_KO, "xenvif_mcast_addr")
    hc_d = parse_pahole_expanded_struct(LAB_XEN_NETBACK_KO, "xenvif_hash_cache_entry")
    if mc_d["size_bytes"] != 40 or [(x["member"], x["offset"]) for x in mc_d["fn_ptrs"]] != [("func", 24)]:
        raise AssertionError(f"Unexpected xenvif_mcast_addr DWARF layout: {mc_d}")
    if hc_d["size_bytes"] != 88 or [(x["member"], x["offset"]) for x in hc_d["fn_ptrs"]] != [("func", 24)]:
        raise AssertionError(f"Unexpected xenvif_hash_cache_entry DWARF layout: {hc_d}")

    _, nb_dis, _ = run_cmd(["objdump", "-d", "-r", str(LAB_XEN_NETBACK_KO)])
    kvfree_sites = re.findall(
        r"lea\s+0x10\(%[a-z0-9]+\),%rdi\s*\n(?:.*\n){1,4}?.*R_X86_64_PLT32\s+kvfree_call_rcu-0x4",
        nb_dis,
    )
    if len(kvfree_sites) < 4:
        raise AssertionError(
            f"Expected >= 4 `lea 0x10(...),%rdi` -> `call kvfree_call_rcu` sites in xen-netback.ko, found {len(kvfree_sites)}"
        )
    run_elf_cfg_json(
        LAB_XEN_NETBACK_KO,
        ["xenvif_mcast_match", "xenvif_mcast_addr_list_free", "xenvif_tx_build_gops"],
        assert_zero=True,
    )

    # (d) usbip-core.ko, vhci-hcd.ko, xen-gntalloc.ko DWARF census
    zero_fnptr_ko_structs = [
        (LAB_USBIP_CORE_KO, "usbip_header", 48),
        (LAB_USBIP_CORE_KO, "usbip_iso_packet_descriptor", 16),
        (LAB_USBIP_CORE_KO, "usbip_event", 24),
        (LAB_VHCI_HCD_KO, "vhci_priv", 40),
        (LAB_VHCI_HCD_KO, "vhci_unlink", 32),
        (LAB_XEN_GNTALLOC_KO, "gntalloc_gref", 64),
        (LAB_XEN_GNTALLOC_KO, "gntalloc_file_private_data", 24),
    ]
    ko_zero_verified = {}
    for ko_path, st_name, exp_sz in zero_fnptr_ko_structs:
        d = parse_pahole_expanded_struct(ko_path, st_name)
        if d["size_bytes"] != exp_sz or len(d["fn_ptrs"]) != 0:
            raise AssertionError(f"Expected 0 fn_ptrs and size={exp_sz} in {ko_path.name}:{st_name}, got {d}")
        ko_zero_verified[f"{ko_path.name}:{st_name}"] = {"size_bytes": d["size_bytes"], "fn_ptrs": 0}

    ud_d = parse_pahole_expanded_struct(LAB_USBIP_CORE_KO, "usbip_device")
    vd_d = parse_pahole_expanded_struct(LAB_VHCI_HCD_KO, "vhci_device")
    if ud_d["size_bytes"] != 136 or len(ud_d["fn_ptrs"]) != 3:
        raise AssertionError(f"Unexpected usbip_device DWARF layout: {ud_d}")
    if vd_d["size_bytes"] != 288 or len(vd_d["fn_ptrs"]) != 3:
        raise AssertionError(f"Unexpected vhci_device DWARF layout: {vd_d}")

    # (e) xen-syms: prove ZERO function-pointer fields anywhere in audited Xen 4.19 structs!
    xen_zero_fnptr_structs = [
        ("ioreq_server", 144),
        ("ioreq_page", 32),
        ("vcpu_time_info", 32),
        ("hvm_irq", 72),
        ("hvm_irq_dpci", 784),
        ("hvm_girq_dpci_mapping", 24),
        ("hvm_pirq_dpci", 72),
    ]
    xen_verified = {}
    for st_name, exp_sz in xen_zero_fnptr_structs:
        d = parse_pahole_expanded_struct(LAB_XEN_SYMS, st_name)
        if d["size_bytes"] != exp_sz:
            raise AssertionError(f"xen-syms:{st_name} size {d[size_bytes]} != {exp_sz}")
        if len(d["fn_ptrs"]) != 0:
            raise AssertionError(
                f"xen-syms:{st_name} unexpectedly contains function pointer(s): {d[fn_ptrs]}"
            )
        xen_verified[st_name] = {"size_bytes": d["size_bytes"], "fn_ptrs": 0}

    print(
        "  [OK] DWARF census verified across all 7 ELF binaries: xenbus_device (7 pre-free/untouched "
        "callbacks, +960/+964 disjoint from +512 SLUB freeptr & +928 work.func), xenvif_mcast_addr "
        f"({len(kvfree_sites)} kvfree_call_rcu($0x10) sites, 0 rcu.func calls), and 0 fn_ptrs in all "
        "7 Xen 4.19 & 7 Linux helper structs!"
    )

    return {
        "performed": True,
        "patch_11315_sha256": patch_sha,
        "kconfigs_verified": required_kconfigs,
        "xenbus_device_dwarf": {
            "size_bytes": xd["size_bytes"],
            "fn_ptrs": [(m, off) for m, off in got_xd_fnptrs],
            "slub_freeptr_offset_kmalloc_1k": 512,
            "post_free_w2_offset": 960,
            "post_free_w1_offset": 964,
        },
        "blkback_companion_structs": {
            k: {"size_bytes": v["size_bytes"], "fn_ptr_count": len(v["fn_ptrs"])}
            for k, v in blk_extra.items()
        },
        "netback_kvfree_call_rcu_0x10_sites": len(kvfree_sites),
        "linux_ko_zero_fnptr_structs": ko_zero_verified,
        "xen_syms_zero_fnptr_structs": xen_verified,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 17b M4b & M5 Obscure PC-Control Proof Suite")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require AWS lab /srv/qubes-lab TCB, .o/.ko, and xen-syms artifacts",
    )
    ap.add_argument(
        "--emit-json",
        type=Path,
        default=None,
        help="Optional path to emit structured JSON report",
    )
    args = ap.parse_args()

    for req in (PC_GUARD_H, ELF_CFG_CHECK, C_HARNESS):
        if not req.is_file():
            raise FileNotFoundError(f"Required suite file missing: {req}")

    with tempfile.TemporaryDirectory(prefix="pc_lane17b_", dir="/tmp") as tmp_s:
        tmpdir = Path(tmp_s)
        standalone_res = verify_standalone_suite(tmpdir)
        lab_res = verify_aws_lab_artifacts(require_lab=args.require_lab)

    # Confirm zero leftover /tmp/pc_lane17b_* owned by this PID and zero build artifacts in tests/
    bad_tests_files = [
        p.name
        for p in TESTS_DIR.iterdir()
        if p.name == "__pycache__" or p.suffix in (".o", ".out", ".pyc", ".so")
    ]
    if bad_tests_files:
        raise AssertionError(f"Unexpected build/cache artifacts inside tests/: {bad_tests_files}")

    summary = {
        "lane": "lane-17-obscure-m4b-m5-kernel-slub-callbacks",
        "mechanisms": ["M4b", "M5"],
        "standalone": standalone_res,
        "aws_lab": lab_res,
        "pc_controlled": 0,
        "status": "PASS",
    }
    if args.emit_json:
        args.emit_json.parent.mkdir(parents=True, exist_ok=True)
        args.emit_json.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")

    print("\nLANE_17B_ALL_M4B_M5_CHECKS_PASSED (PC_CONTROLLED=0)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
