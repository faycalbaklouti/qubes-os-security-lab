#!/usr/bin/env python3
"""
Lane 20 (lane-20-chain-blkback-slub-reclaim-dom0):
Multi-Step Linux 6.18 Kernel Slab-Reclaim, Saturating refcount_t, PV-dom0
(No-SMEP) Upper-32-Bit Pointer-Wrap, SLUB/LIST_HARDENED Double-Free, and
Intra-VM 3-Ioctl Chain Verification Runner.

Supports:
  - Full AWS Lab mode (`--require-lab`, or automatic when /srv/qubes-lab is mounted)
  - Clean-clone standalone mode (`sudo -n unshare -m` with empty tmpfs over /srv/qubes-lab)

All temporary compiler outputs and caches are confined to `/tmp/pc_lane20_*`
and cleaned up on exit. Zero build artifacts or `__pycache__` directories are
written under `tests/`.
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
C_HARNESS = TESTS_DIR / "test_chain_blkback_slub_reclaim.c"
VENDORED_CENSUS_JSON = TESTS_DIR / "vendor_extracts" / "kmalloc_1k_dwarf_census.json"


def locate_common_dir() -> Path:
    candidates = [
        LANE_DIR.parent / "common",
                Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
        Path("/srv/qubes-lab/tracker/reproducers/pc-control-proofs/common"),
    ]
    for cand in candidates:
        if (cand / "pc_guard.h").is_file() and (cand / "elf_cfg_check.py").is_file():
            return cand.resolve()
    raise FileNotFoundError(
        "Could not locate common/{pc_guard.h,elf_cfg_check.py} relative to lane-20"
    )


LAB_KO_DIR = Path("/srv/qubes-lab/runs/wave3-linux-kernel/out/ko")
LAB_OUT_DIR = Path("/srv/qubes-lab/runs/wave3-linux-kernel/out")
LAB_REFCOUNT_H = Path("/srv/qubes-lab/tcb/linux-6.18/include/linux/refcount.h")
LAB_REFCOUNT_C = Path("/srv/qubes-lab/tcb/linux-6.18/lib/refcount.c")
LAB_SLUB_C = Path("/srv/qubes-lab/tcb/linux-6.18/mm/slub.c")
LAB_SLAB_COMMON_C = Path("/srv/qubes-lab/tcb/linux-6.18/mm/slab_common.c")
LAB_KERNEL_CONFIG = Path("/srv/qubes-lab/tcb/qubes-kernel-base.config")

EXPECTED_PATCH_SHA256 = {
    "11315-linux-xen-blkback-events-uaf.patch": (
        "d36dd19f22d0c994218f3ad7c53eab06a37c6485e56fe449df8057a3ea0a84e1"
    ),
    "11328a-linux-xen-netback-mcast-locking.patch": (
        "cc0a3db30f76f79bbb08834dd3bb4c84099fc44ca484fbe937ef3f86255cf6e2"
    ),
    "11331b-linux-xen-gntalloc.patch": (
        "514af4762e3e6e8d7a12ad0af707635c25faf945d66a6bfcb0107cc5e962221b"
    ),
    "11331c-linux-xen-gntdev.patch": (
        "f47e44d8406db59f3f87320776bdb9a524d96d5b208d7826fc8256179d151f56"
    ),
    "11331d-linux-xen-evtchn.patch": (
        "32f70646d3df387f7827632fedd1e33fd64766d5e94d3b2cc0b1144635f079d6"
    ),
}

STANDALONE_ZERO_INDIRECT_FNS = [
    "k_refcount_set",
    "k_refcount_read",
    "k_refcount_warn_saturate",
    "k_refcount_add",
    "k_refcount_inc",
    "k_refcount_sub_and_test",
    "k_refcount_dec_and_test",
    "raw_unhardened_atomic_dec_and_test",
    "k_slub_freeptr_offset",
    "k_slub_encode_freeptr",
    "k_slub_decode_freeptr",
    "k_slub_set_freepointer_hardened",
    "k_kmalloc_random_bucket",
    "k_list_add_valid_or_trap",
    "k_list_del_valid_or_trap",
    "c2a_get_device",
    "c2a_irq_info_evtchn_setup",
    "c2a_handle_irq_for_port",
    "c2a_unbind_from_irq",
    "c2a_delayed_free_irq",
    "pv_dom0_mmu_ifetch_check",
    "c2a_step2c_clamped_copy",
    "c2b_kvfree_call_rcu_enqueue",
    "c2b_kvfree_rcu_drain_batch",
    "c2b_xenvif_mcast_del",
    "c2c_dev_xen_open_gate",
    "c2c_gntdev_find_normal_page",
    "c2c_evtchn_ioctl_bind_static",
]

DWARF_TAG_RE = re.compile(r"^\s*<(\d+)><([0-9a-fA-F]+)>:\s+Abbrev Number:\s+\d+\s+\((DW_TAG_\w+)\)")
DWARF_CU_RE = re.compile(r"^\s*Compilation Unit @ offset (0x[0-9a-fA-F]+):")
DWARF_NAME_RE = re.compile(r"DW_AT_name\s*:\s*(?:\([^)]*\):\s*)?(.+)$")
DWARF_SIZE_RE = re.compile(r"DW_AT_byte_size\s*:\s*(0x[0-9a-fA-F]+|\d+)")
DWARF_UB_RE = re.compile(r"DW_AT_upper_bound\s*:\s*(0x[0-9a-fA-F]+|\d+)")
DWARF_TYPE_RE = re.compile(r"DW_AT_type\s*:\s*<(0x[0-9a-fA-F]+)>")
DWARF_LOC_RE = re.compile(
    r"DW_AT_data_member_location\s*:\s*(?:(0x[0-9a-fA-F]+|\d+)|.*DW_OP_plus_uconst:\s*(\d+))"
)
DWARF_DECL_RE = re.compile(r"DW_AT_declaration\s*:\s*1")


def run_cmd(cmd, *, check=True, env=None):
    if (
        cmd
        and Path(str(cmd[0])).name.startswith("clang")
        and any("-fsanitize=" in str(x) and "undefined" in str(x) for x in cmd)
        and "-fno-sanitize=function" not in [str(x) for x in cmd]
    ):
        cmd = [*cmd, "-fno-sanitize=function"]
    merged_env = os.environ.copy()
    merged_env["PYTHONDONTWRITEBYTECODE"] = "1"
    if env:
        merged_env.update(env)
    proc = subprocess.run(
        cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        env=merged_env,
    )
    out = proc.stdout.decode("utf-8", errors="replace")
    err = proc.stderr.decode("utf-8", errors="replace")
    if check and proc.returncode != 0:
        raise RuntimeError(
            f"Command failed (rc={proc.returncode}): {' '.join(map(str, cmd))}\n"
            f"STDOUT:\n{out}\nSTDERR:\n{err}"
        )
    return proc.returncode, out, err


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


def run_elf_cfg_json(elf_cfg_script: Path, binary: Path, fns, *, assert_zero=True):
    cmd = [sys.executable, "-B", str(elf_cfg_script), str(binary), "--json"]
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


def scan_dwarf_kmalloc_1k(elf_path: Path) -> dict:
    """Parse DWARF debug_info via `readelf -wi` for structs in [513..1024] bytes."""
    _, wi, _ = run_cmd(["readelf", "-wi", str(elf_path)], check=True)
    dies = {}
    stack = []
    cur = None

    for line in wi.splitlines():
        if DWARF_CU_RE.match(line):
            stack = []
            cur = None
            continue
        m = DWARF_TAG_RE.match(line)
        if m:
            lvl = int(m.group(1))
            off = int(m.group(2), 16)
            tag = m.group(3)
            node = {
                "off": off,
                "lvl": lvl,
                "tag": tag,
                "name": None,
                "size": None,
                "ub": None,
                "type": None,
                "loc": 0,
                "decl": False,
                "children": [],
            }
            dies[off] = node
            while stack and stack[-1]["lvl"] >= lvl:
                stack.pop()
            if stack:
                stack[-1]["children"].append(node)
            stack.append(node)
            cur = node
            continue
        if cur is None:
            continue
        mn = DWARF_NAME_RE.search(line)
        if mn:
            cur["name"] = mn.group(1).strip()
            continue
        ms = DWARF_SIZE_RE.search(line)
        if ms:
            v = ms.group(1)
            cur["size"] = int(v, 16) if v.startswith("0x") else int(v)
            continue
        mu = DWARF_UB_RE.search(line)
        if mu:
            v = mu.group(1)
            cur["ub"] = int(v, 16) if v.startswith("0x") else int(v)
            continue
        mt = DWARF_TYPE_RE.search(line)
        if mt:
            cur["type"] = int(mt.group(1), 16)
            continue
        ml = DWARF_LOC_RE.search(line)
        if ml:
            v = ml.group(1) or ml.group(2)
            cur["loc"] = int(v, 16) if v.startswith("0x") else int(v)
            continue
        if DWARF_DECL_RE.search(line):
            cur["decl"] = True

    def classify_type(toff, seen=None):
        if seen is None:
            seen = set()
        if toff is None or toff in seen or toff not in dies:
            return {
                "size": 0,
                "is_fnptr": False,
                "is_refcount": False,
                "type_desc": "unknown",
                "agg_die": None,
            }
        seen.add(toff)
        d = dies[toff]
        tag = d["tag"]
        nm = d["name"] or ""
        if tag == "DW_TAG_typedef":
            inner = classify_type(d["type"], seen)
            is_rc = inner["is_refcount"] or (nm == "refcount_t")
            return {**inner, "is_refcount": is_rc, "type_desc": nm or inner["type_desc"]}
        if tag in (
            "DW_TAG_const_type",
            "DW_TAG_volatile_type",
            "DW_TAG_restrict_type",
            "DW_TAG_atomic_type",
        ):
            return classify_type(d["type"], seen)
        if tag == "DW_TAG_pointer_type":
            sz = d["size"] if d["size"] is not None else 8
            target = dies.get(d["type"])
            cur_t = target
            hop = 0
            while (
                cur_t
                and cur_t["tag"]
                in ("DW_TAG_typedef", "DW_TAG_const_type", "DW_TAG_volatile_type")
                and hop < 8
            ):
                cur_t = dies.get(cur_t["type"])
                hop += 1
            is_fp = bool(cur_t and cur_t["tag"] == "DW_TAG_subroutine_type")
            tname = target["name"] if (target and target["name"]) else ""
            tdesc = "fn_ptr" if is_fp else f"ptr({tname})"
            return {
                "size": sz,
                "is_fnptr": is_fp,
                "is_refcount": False,
                "type_desc": tdesc,
                "agg_die": None,
            }
        if tag in ("DW_TAG_structure_type", "DW_TAG_union_type"):
            is_rc = nm == "refcount_struct"
            return {
                "size": d["size"] or 0,
                "is_fnptr": False,
                "is_refcount": is_rc,
                "type_desc": f"struct {nm}".strip(),
                "agg_die": d,
            }
        if tag == "DW_TAG_array_type":
            elem = classify_type(d["type"], set(seen))
            cnt = 1
            for ch in d["children"]:
                if ch["tag"] == "DW_TAG_subrange_type" and ch["ub"] is not None:
                    cnt *= ch["ub"] + 1
            arr_sz = d["size"] if d["size"] is not None else elem["size"] * cnt
            return {
                "size": arr_sz,
                "is_fnptr": elem["is_fnptr"],
                "is_refcount": elem["is_refcount"],
                "type_desc": f"array[{cnt} x {elem['type_desc']}]",
                "agg_die": None,
            }
        return {
            "size": d["size"] or 0,
            "is_fnptr": False,
            "is_refcount": False,
            "type_desc": nm or tag,
            "agg_die": None,
        }

    def flatten_leaves(struct_die, base_off=0, prefix="", inherited_rc=False, depth=0):
        leaves = []
        if depth > 12:
            return leaves
        for ch in struct_die["children"]:
            if ch["tag"] != "DW_TAG_member":
                continue
            moff = base_off + (ch["loc"] or 0)
            mname = ch["name"] or "<anon>"
            full_name = f"{prefix}.{mname}" if prefix else mname
            ti = classify_type(ch["type"])
            is_rc = inherited_rc or ti["is_refcount"]
            if ti["agg_die"] is not None and ti["agg_die"]["children"]:
                sub = flatten_leaves(ti["agg_die"], moff, full_name, is_rc, depth + 1)
                if sub:
                    leaves.extend(sub)
                    continue
            leaves.append(
                {
                    "field": full_name,
                    "offset": moff,
                    "size": ti["size"],
                    "is_fnptr": ti["is_fnptr"],
                    "is_refcount": is_rc,
                    "type_desc": ti["type_desc"],
                }
            )
        return leaves

    results = {}
    for d in dies.values():
        if d["lvl"] == 1 and d["tag"] == "DW_TAG_structure_type" and not d["decl"]:
            sz = d["size"]
            if sz is not None and 513 <= sz <= 1024:
                nm = d["name"] or "<anon>"
                if nm not in results:
                    results[nm] = {"size": sz, "leaves": flatten_leaves(d)}
    return results


def assert_guard_output_clean(stdout_txt: str, *, post_fix: bool) -> None:
    if "pc_unknown=1" in stdout_txt or "PC_CONTROLLED=UNKNOWN" in stdout_txt or "msg_valid=0" in stdout_txt:
        raise AssertionError(f"Forbidden unknown/missing pc_guard telemetry:\n{stdout_txt}")
    report_lines = [ln for ln in stdout_txt.splitlines() if ln.startswith("[c2")]
    if len(report_lines) != 7:
        raise AssertionError(f"Expected 7 pc_guard chain reports, got {len(report_lines)}:\n{stdout_txt}")
    for ln in report_lines:
        if " synthetic_raw_atomic_bypass_contrast]" in ln or "[c2a_step2a_synthetic_raw_atomic_bypass_contrast]" in ln:
            exp_ctrl = "PC_CONTROLLED=0" if post_fix else "PC_CONTROLLED=1"
            if exp_ctrl not in ln:
                raise AssertionError(f"Unexpected synthetic raw-atomic contrast result: {ln}")
        else:
            if "PC_CONTROLLED=0" not in ln or "canary_hits=0" not in ln:
                raise AssertionError(f"Unexpected PC control on Linux 6.18 chain line: {ln}")
            if post_fix and "exit=0 sig=0" not in ln:
                raise AssertionError(f"Expected clean exit=0 sig=0 post-fix, got: {ln}")


def verify_vendored_census_schema() -> dict:
    if not VENDORED_CENSUS_JSON.is_file():
        raise FileNotFoundError(f"Missing vendored DWARF census JSON: {VENDORED_CENSUS_JSON}")
    data = json.loads(VENDORED_CENSUS_JSON.read_text(encoding="utf-8"))
    if data.get("schema") != "qubes-pc-chains-kmalloc-1k-dwarf-census-v1":
        raise AssertionError("Unexpected vendored DWARF census schema version")
    if data["ko_modules_scanned"] != 12 or data["unique_structs_in_513_1024_across_ko"] != 44:
        raise AssertionError(f"Unexpected vendored module/struct counts: {data}")
    if data["structs_reaching_960_967_count"] != 6:
        raise AssertionError(f"Expected 6 structs > 960B, got {data['structs_reaching_960_967_count']}")
    if data["fnptr_fields_overlapping_960_967"] != 0 or data["refcount_t_fields_overlapping_960_967"] != 0:
        raise AssertionError("Expected 0 fn_ptr and 0 refcount_t fields at [960..967] in vendored census")
    pos = data["positive_calibration_anywhere_in_0_1023"]
    if pos["structs_with_fnptr_anywhere"] < 20 or pos["structs_with_refcount_t_anywhere"] < 15:
        raise AssertionError(f"Vendored positive calibration unexpectedly low: {pos}")
    return data


def verify_standalone_matrix(tmpdir: Path, common_dir: Path) -> dict:
    elf_cfg_script = common_dir / "elf_cfg_check.py"
    compilers = discover_compilers()
    per_cc = {}

    for cc in compilers:
        print(f"=== [Standalone Multi-Step Chain Matrix ({cc}): ELF CFG + DWARF + pc_guard + ASan/UBSan] ===")
        base_cflags = [
            cc,
            "-std=c11",
            "-O2",
            "-g",
            "-Wall",
            "-Wextra",
            "-Werror",
            "-pthread",
            f"-I{common_dir}",
        ]
        pre_o = tmpdir / f"lane20_{cc}_pre.o"
        post_o = tmpdir / f"lane20_{cc}_post.o"
        run_cmd([*base_cflags, "-c", str(C_HARNESS), "-o", str(pre_o)])
        run_cmd([*base_cflags, "-DFIX_APPLIED", "-c", str(C_HARNESS), "-o", str(post_o)])

        # 1. Static ELF CFG check across all 28 modeled kernel functions + positive control
        cfg_pre = run_elf_cfg_json(elf_cfg_script, pre_o, STANDALONE_ZERO_INDIRECT_FNS, assert_zero=True)
        cfg_post = run_elf_cfg_json(elf_cfg_script, post_o, STANDALONE_ZERO_INDIRECT_FNS, assert_zero=True)
        for label_o, cfg_d in (("pre.o", cfg_pre), ("post.o", cfg_post)):
            found_keys = list(cfg_d["functions"].keys())
            for req_fn in STANDALONE_ZERO_INDIRECT_FNS:
                if not any(k == req_fn or k.startswith(req_fn + ".") for k in found_keys):
                    raise AssertionError(f"{cc} {label_o} missing function {req_fn}")
        cfg_pos = run_elf_cfg_json(
            elf_cfg_script, pre_o, ["c2a_positive_ctrl_put_device"], assert_zero=False
        )
        pos_rec = cfg_pos["functions"]["c2a_positive_ctrl_put_device"]
        pos_icalls = len(pos_rec["dynamic_indirect_calls"]) + len(pos_rec["dynamic_indirect_jmps"])
        if pos_icalls < 1:
            raise AssertionError(f"{cc}: positive CFG control indirect branch not detected")

        # 2. Live readelf -wi DWARF [513..1024] [960..967] positive + negative calibration on pre.o
        o_dwarf = scan_dwarf_kmalloc_1k(pre_o)
        for req_st in ("k_xenbus_device", "c2a_victim_refcount_1k", "c2a_victim_fnptr_1k"):
            if req_st not in o_dwarf:
                raise AssertionError(f"{cc}: missing DWARF struct {req_st} in {pre_o}")
        xd_ov = [
            l for l in o_dwarf["k_xenbus_device"]["leaves"]
            if l["offset"] < 968 and (l["offset"] + max(l["size"], 1)) > 960
        ]
        if not xd_ov or any(l["is_fnptr"] or l["is_refcount"] for l in xd_ov):
            raise AssertionError(f"{cc}: k_xenbus_device [960..967] unexpected fnptr/refcount: {xd_ov}")
        rc_ov = [
            l for l in o_dwarf["c2a_victim_refcount_1k"]["leaves"]
            if l["offset"] < 968 and (l["offset"] + max(l["size"], 1)) > 960
        ]
        if not any(l["is_refcount"] for l in rc_ov):
            raise AssertionError(f"{cc}: DWARF scanner failed positive refcount_t calibration at +960: {rc_ov}")
        fp_ov = [
            l for l in o_dwarf["c2a_victim_fnptr_1k"]["leaves"]
            if l["offset"] < 968 and (l["offset"] + max(l["size"], 1)) > 960
        ]
        if not any(l["is_fnptr"] for l in fp_ov):
            raise AssertionError(f"{cc}: DWARF scanner failed positive fn_ptr calibration at +960: {fp_ov}")
        print(
            f"  [1/3] ELF CFG & DWARF Calibration PASS ({cc}): {len(STANDALONE_ZERO_INDIRECT_FNS)}/28 fns "
            f"have 0 indirect branches (pos_ctrl={pos_icalls}); DWARF [960..967] detects refcount_t & fn_ptr"
        )

        # 3. Native -O2 pc_guard pre-fix & post-fix execution
        pre_bin = tmpdir / f"lane20_{cc}_pre"
        post_bin = tmpdir / f"lane20_{cc}_post"
        run_cmd([*base_cflags, str(C_HARNESS), "-o", str(pre_bin)])
        run_cmd([*base_cflags, "-DFIX_APPLIED", str(C_HARNESS), "-o", str(post_bin)])

        _, pre_out, _ = run_cmd([str(pre_bin)], check=True)
        for ln in pre_out.strip().splitlines():
            print(f"    {ln}")
        assert_guard_output_clean(pre_out, post_fix=False)

        _, post_out, _ = run_cmd([str(post_bin)], check=True)
        for ln in post_out.strip().splitlines():
            print(f"    {ln}")
        assert_guard_output_clean(post_out, post_fix=True)
        print(f"  [2/3] Native -O2 pc_guard PASS ({cc}): 7/7 multi-step subtests verified (pc_unknown=0)")

        # 4. ASan + UBSan + LSan pre-fix FAIL -> post-fix PASS
        san_flags = [*base_cflags, "-fsanitize=address,undefined"]
        asan_pre = tmpdir / f"lane20_{cc}_asan_pre"
        asan_post = tmpdir / f"lane20_{cc}_asan_post"
        run_cmd([*san_flags, str(C_HARNESS), "-o", str(asan_pre)])
        run_cmd([*san_flags, "-DFIX_APPLIED", str(C_HARNESS), "-o", str(asan_post)])

        # Forked pc_guard under ASan+UBSan (verifies msg_valid=1, pc_unknown=0 under sanitizers too)
        _, asan_pre_guard_out, _ = run_cmd(
            [str(asan_pre)], env={"ASAN_OPTIONS": "detect_leaks=0"}, check=True
        )
        assert_guard_output_clean(asan_pre_guard_out, post_fix=False)

        asan_probes = [
            ("--asan-pre-c2a-w2", "heap-use-after-free", "960 bytes inside of 1024-byte region"),
            ("--asan-pre-c2a-w1", "heap-use-after-free", "964 bytes inside of 1024-byte region"),
            ("--asan-pre-c2c-gntalloc", "heap-use-after-free", "64-byte region"),
            ("--asan-pre-c2c-gntdev", "heap-buffer-overflow", "16-byte region"),
            ("--asan-pre-c2c-evtchn", "heap-use-after-free", "136-byte region"),
        ]
        probe_rcs = {}
        for flag, kind, region_tok in asan_probes:
            rc_p, _, err_p = run_cmd([str(asan_pre), flag], check=False)
            if rc_p == 0 or f"AddressSanitizer: {kind}" not in err_p or region_tok not in err_p:
                raise AssertionError(
                    f"{cc} ASan pre-fix probe {flag} did not catch expected {kind} ({region_tok}):\n{err_p}"
                )
            probe_rcs[flag] = rc_p

        strict_san_env = {
            "ASAN_OPTIONS": "detect_leaks=1:halt_on_error=1",
            "UBSAN_OPTIONS": "halt_on_error=1:print_stacktrace=1",
        }
        _, asan_post_guard_out, _ = run_cmd([str(asan_post)], env=strict_san_env, check=True)
        assert_guard_output_clean(asan_post_guard_out, post_fix=True)
        _, asan_post_direct_out, _ = run_cmd(
            [str(asan_post), "--direct-all"], env=strict_san_env, check=True
        )
        if "LANE_20_DIRECT_ALL_POST_FIX_PASS" not in asan_post_direct_out:
            raise AssertionError(f"{cc}: missing direct-all ASan post-fix pass token")
        print(
            f"  [3/3] ASan+UBSan+LSan PASS ({cc}): 5/5 pre-fix heap probes caught -> post-fix exit=0 (0 leaks)"
        )

        per_cc[cc] = {
            "elf_cfg_functions_zero_indirect": len(STANDALONE_ZERO_INDIRECT_FNS),
            "positive_ctrl_indirect_branches": pos_icalls,
            "dwarf_o_positive_refcount_t_at_960": True,
            "dwarf_o_positive_fnptr_at_960": True,
            "pc_guard_subtests": 7,
            "asan_pre_fix_probe_rcs": probe_rcs,
            "asan_post_fix_rc": 0,
        }

    return {"compilers": compilers, "per_compiler": per_cc}


def verify_aws_lab_dwarf_and_tcb(vendored_census: dict, common_dir: Path, require_lab: bool) -> dict:
    if not LAB_KO_DIR.is_dir() or not LAB_REFCOUNT_H.is_file():
        if require_lab:
            raise FileNotFoundError(
                f"--require-lab specified, but AWS lab paths ({LAB_KO_DIR}, {LAB_REFCOUNT_H}) are unavailable"
            )
        print("\n[CLEAN-CLONE MODE] /srv/qubes-lab not mounted; verified vendored DWARF census JSON.")
        return {
            "performed": False,
            "mode": "clean_clone_vendored_census",
            "vendored_structs_in_513_1024": vendored_census["unique_structs_in_513_1024_across_ko"],
            "vendored_fnptr_at_960_967": vendored_census["fnptr_fields_overlapping_960_967"],
            "vendored_refcount_t_at_960_967": vendored_census["refcount_t_fields_overlapping_960_967"],
        }

    print("\n=== [AWS Lab Cross-Check: Live 12-.ko DWARF [513..1024] [960..967] Census, Linux 6.18 TCB, & Patches] ===")
    for p in (LAB_REFCOUNT_H, LAB_REFCOUNT_C, LAB_SLUB_C, LAB_SLAB_COMMON_C, LAB_KERNEL_CONFIG):
        if not p.is_file():
            raise FileNotFoundError(f"Missing required Linux 6.18 TCB file: {p}")

    kos = sorted(LAB_KO_DIR.glob("*.ko"))
    events_o = LAB_KO_DIR / "events_base.o"
    if len(kos) != 12 or not events_o.is_file():
        raise AssertionError(f"Expected 12 .ko files + events_base.o in {LAB_KO_DIR}, found {len(kos)}")

    # 1. Live readelf -wi DWARF scan across all 12 .ko files + events_base.o
    live_merged = {}
    for ko in kos:
        sha = hashlib.sha256(ko.read_bytes()).hexdigest()
        exp_sha = vendored_census["per_ko_summary"][ko.name]["sha256"]
        if sha != exp_sha:
            raise AssertionError(f"SHA-256 mismatch on {ko.name}: {sha} != {exp_sha}")
        res = scan_dwarf_kmalloc_1k(ko)
        for nm, info in res.items():
            live_merged.setdefault(nm, info)

    if len(live_merged) != vendored_census["unique_structs_in_513_1024_across_ko"]:
        raise AssertionError(
            f"Live DWARF struct count {len(live_merged)} != vendored {vendored_census['unique_structs_in_513_1024_across_ko']}"
        )

    live_reaching = {nm: info for nm, info in live_merged.items() if info["size"] > 960}
    if len(live_reaching) != 6:
        raise AssertionError(f"Expected 6 structs > 960B in live DWARF scan, got {sorted(live_reaching)}")

    for nm, info in live_reaching.items():
        ov = [
            l for l in info["leaves"]
            if l["offset"] < 968 and (l["offset"] + max(l["size"], 1)) > 960
        ]
        if any(l["is_fnptr"] for l in ov) or any(l["is_refcount"] for l in ov):
            raise AssertionError(f"Unexpected fn_ptr or refcount_t at [960..967] in {nm}: {ov}")

    # Cross-check with pahole --sizes & pahole -E when pahole is installed
    pahole_checked = False
    if shutil.which("pahole"):
        pahole_structs = set()
        for ko in kos:
            _, pout, _ = run_cmd(["pahole", "--sizes", str(ko)], check=True)
            for line in pout.splitlines():
                parts = line.split()
                if len(parts) >= 2 and parts[1].isdigit():
                    st_nm, st_sz = parts[0], int(parts[1])
                    if 513 <= st_sz <= 1024:
                        pahole_structs.add((st_nm, st_sz))
        if len(pahole_structs) != 44:
            raise AssertionError(f"pahole --sizes found {len(pahole_structs)} != 44 structs in [513..1024]")
        pahole_checked = True

    ev_dwarf = scan_dwarf_kmalloc_1k(events_o)
    for nm, info in ev_dwarf.items():
        if info["size"] > 960 and nm not in live_reaching:
            raise AssertionError(f"Unexpected >960B struct in events_base.o: {nm}")
    print(
        f"  [1/3] Live DWARF Census PASS: 12 .ko modules + events_base.o -> 44 unique kmalloc-1k structs, "
        f"6 reaching [960..967], 0 fn_ptrs & 0 refcount_t at [960..967] (pahole_cross_check={pahole_checked})"
    )

    # 2. Verify Linux 6.18 include/linux/refcount.h, mm/slub.c, & qubes-kernel-base.config
    refcount_txt = LAB_REFCOUNT_H.read_text(encoding="utf-8", errors="replace")
    for needle in (
        "#define REFCOUNT_SATURATED\t(INT_MIN / 2)",
        "if (old > 0 && old == i)",
        "if (unlikely(old <= 0 || old - i < 0))",
        "refcount_warn_saturate(r, REFCOUNT_SUB_UAF);",
    ):
        if needle not in refcount_txt:
            raise AssertionError(f"Missing expected refcount_t logic in {LAB_REFCOUNT_H}: {needle}")

    slub_txt = LAB_SLUB_C.read_text(encoding="utf-8", errors="replace")
    for needle in (
        "s->offset = ALIGN_DOWN(s->object_size / 2, sizeof(void *));",
        "encoded = (unsigned long)ptr ^ s->random ^ swab(ptr_addr);",
        "BUG_ON(object == fp);",
    ):
        if needle not in slub_txt:
            raise AssertionError(f"Missing expected SLUB logic in {LAB_SLUB_C}: {needle}")

    kcfg_txt = LAB_KERNEL_CONFIG.read_text(encoding="utf-8", errors="replace")
    for kopt in (
        "CONFIG_LIST_HARDENED=y",
        "CONFIG_BUG_ON_DATA_CORRUPTION=y",
        "CONFIG_SLAB_FREELIST_HARDENED=y",
        "CONFIG_SLAB_FREELIST_RANDOM=y",
        "CONFIG_RANDOM_KMALLOC_CACHES=y",
        "CONFIG_INIT_ON_FREE_DEFAULT_ON=y",
        "CONFIG_STRICT_KERNEL_RWX=y",
    ):
        if kopt not in kcfg_txt:
            raise AssertionError(f"Missing expected kernel config {kopt} in {LAB_KERNEL_CONFIG}")
    print("  [2/3] Linux 6.18 TCB Source & Kconfig PASS: refcount.h, mm/slub.c, & hardening flags verified")

    # 3. Verify real ELF CFG across all 3 chains' .o/.ko binaries + verified patch SHA-256s
    elf_cfg_script = common_dir / "elf_cfg_check.py"
    real_cfg_targets = [
        (events_o, ["__unbind_from_irq", "handle_irq_for_port", "delayed_free_irq", "xen_irq_info_evtchn_setup"]),
        (LAB_KO_DIR / "xen-blkback.ko", ["xen_blkbk_remove", "xen_blkif_deferred_free", "xen_blkif_disconnect", "frontend_changed"]),
        (LAB_KO_DIR / "xen-netback.ko", ["xenvif_mcast_match", "xenvif_mcast_addr_list_free", "xenvif_tx_build_gops"]),
        (LAB_KO_DIR / "xen-gntalloc.ko", ["__del_gref", "gntalloc_vma_close", "gntalloc_mmap", "gntalloc_ioctl"]),
        (LAB_KO_DIR / "xen-gntdev.ko", ["gntdev_vma_find_normal_page", "gntdev_vma_mremap", "gntdev_ioctl"]),
        (LAB_KO_DIR / "xen-evtchn.ko", ["evtchn_bind_to_user", "evtchn_ioctl", "evtchn_release"]),
    ]
    for bin_path, fn_list in real_cfg_targets:
        run_elf_cfg_json(elf_cfg_script, bin_path, fn_list, assert_zero=True)

    _, ev_dis, _ = run_cmd(["objdump", "-d", "-r", str(events_o)], check=True)
    if "lock decl 0x3c0(%rax)" not in ev_dis or "lock incl 0x3c4(%rax)" not in ev_dis:
        raise AssertionError("Missing +0x3c0 / +0x3c4 atomic instructions in events_base.o")

    verified_patches = {}
    for pname, exp_sha in EXPECTED_PATCH_SHA256.items():
        ppath = LAB_OUT_DIR / pname
        if not ppath.is_file():
            raise FileNotFoundError(f"Missing verified patch artifact: {ppath}")
        got_sha = hashlib.sha256(ppath.read_bytes()).hexdigest()
        if got_sha != exp_sha:
            raise AssertionError(f"Patch SHA-256 mismatch for {pname}: {got_sha} != {exp_sha}")
        verified_patches[pname] = got_sha

    print("  [3/3] Real .ko/.o ELF CFG (21 functions, 0 indirect branches) & 5 Patch SHA-256s PASS")
    return {
        "performed": True,
        "mode": "aws_lab_live_dwarf_and_tcb",
        "ko_modules_scanned": 12,
        "unique_structs_in_513_1024": len(live_merged),
        "structs_reaching_960_967": sorted(live_reaching.keys()),
        "fnptr_at_960_967": 0,
        "refcount_t_at_960_967": 0,
        "pahole_cross_checked": pahole_checked,
        "verified_patches": verified_patches,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description="Lane 20 Multi-Step Kernel Slab-Reclaim Chain Verifier")
    ap.add_argument(
        "--require-lab",
        action="store_true",
        help="Require live /srv/qubes-lab .ko DWARF, Linux 6.18 TCB source, and patch verification",
    )
    ap.add_argument(
        "--emit-json",
        type=Path,
        default=None,
        help="Optional path to emit execution summary JSON",
    )
    args = ap.parse_args()

    common_dir = locate_common_dir()
    if not C_HARNESS.is_file():
        raise FileNotFoundError(f"Missing C harness: {C_HARNESS}")

    vendored_census = verify_vendored_census_schema()

    with tempfile.TemporaryDirectory(prefix="pc_lane20_", dir="/tmp") as tmp_s:
        tmpdir = Path(tmp_s)
        standalone_res = verify_standalone_matrix(tmpdir, common_dir)
        lab_res = verify_aws_lab_dwarf_and_tcb(
            vendored_census, common_dir, require_lab=args.require_lab
        )

    bad_artifacts = [
        p.name
        for p in TESTS_DIR.iterdir()
        if p.name == "__pycache__" or p.suffix in (".o", ".out", ".pyc", ".so")
    ]
    if bad_artifacts:
        raise AssertionError(f"Unexpected build/cache files left inside tests/: {bad_artifacts}")

    summary = {
        "lane": "lane-20-chain-blkback-slub-reclaim-dom0",
        "chains": ["C2-A", "C2-B", "C2-C"],
        "standalone": standalone_res,
        "lab_verification": lab_res,
        "linux618_pc_controlled_pre_fix": 0,
        "pc_controlled_post_fix": 0,
        "status": "PASS",
    }
    if args.emit_json:
        args.emit_json.parent.mkdir(parents=True, exist_ok=True)
        args.emit_json.write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")

    print("\nLANE_20_ALL_MULTI_STEP_CHAIN_CHECKS_PASSED (PC_CONTROLLED=0)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
