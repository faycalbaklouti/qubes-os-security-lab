#!/usr/bin/env python3
# Static ELF / objdump Control-Flow & Indirect-Branch Verifier.

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

FUNC_HDR = re.compile(r"^([0-9a-fA-F]+)\s+<([^>]+)>:$")
RAW_INSN_LINE = re.compile(r"^\s*([0-9a-fA-F]+):\s+([0-9a-fA-F]{2}(?:\s+[0-9a-fA-F]{2})*)\s{2,}(.+)$")
RELOC_LINE = re.compile(r"^\s*[0-9a-fA-F]+:\s+(R_[A-Z0-9_]+)\s+(\S+)$")
COMMENT_ADDR = re.compile(r"#\s*([0-9a-fA-F]+)(?:\s+<([^>]+)>)?")
SEC_HDR_LINE = re.compile(
    r"^\s*\[\s*\d+\]\s+(\S+)\s+\S+\s+([0-9a-fA-F]+)\s+[0-9a-fA-F]+\s+([0-9a-fA-F]+)\s+[0-9a-fA-F]+\s+([A-Za-z0-9]*)\s+"
)
RELRO_LINE = re.compile(r"^\s*GNU_RELRO\s+\S+\s+0x([0-9a-fA-F]+)\s+\S+\s+\S+\s+0x([0-9a-fA-F]+)")

X86_PREFIXES = {
    "notrack", "bnd", "cs", "ds", "es", "fs", "gs", "ss",
    "data16", "addr16", "addr32", "lock",
    "rep", "repe", "repz", "repne", "repnz",
}
CRT_STARTUP_FNS = {
    "deregister_tm_clones",
    "register_tm_clones",
    "__do_global_dtors_aux",
    "frame_dummy",
    "_start",
}


def parse_elf_sections(binary_path: str):
    got_ranges = []
    ro_ranges = []
    rw_ranges = []
    relro_ranges = []
    bind_now = False
    is_rel = False
    try:
        hdr = subprocess.check_output(["readelf", "-W", "-h", binary_path], text=True, errors="replace")
        if re.search(r"Type:\s+REL\b", hdr):
            is_rel = True
    except Exception:
        pass
    if is_rel:
        return {"is_rel": True, "bind_now": False, "got_ranges": [], "ro_ranges": [], "rw_ranges": []}

    try:
        dyn = subprocess.check_output(["readelf", "-W", "-l", "-d", binary_path], text=True, errors="replace")
        if "BIND_NOW" in dyn or re.search(r"FLAGS_1:.*\bNOW\b", dyn):
            bind_now = True
        for line in dyn.splitlines():
            m_rel = RELRO_LINE.match(line)
            if m_rel:
                vaddr = int(m_rel.group(1), 16)
                memsz = int(m_rel.group(2), 16)
                if memsz > 0:
                    relro_ranges.append((vaddr, vaddr + memsz))
    except Exception:
        pass

    try:
        sec_out = subprocess.check_output(["readelf", "-W", "-S", binary_path], text=True, errors="replace")
        for line in sec_out.splitlines():
            m = SEC_HDR_LINE.match(line)
            if not m:
                continue
            name, addr_hex, size_hex, flags = m.group(1), m.group(2), m.group(3), m.group(4)
            addr = int(addr_hex, 16)
            size = int(size_hex, 16)
            if size == 0 or "A" not in flags:
                continue
            lo, hi = addr, addr + size
            if name in (".got", ".got.plt", ".plt", ".plt.got", ".plt.sec"):
                got_ranges.append((lo, hi, name, flags))
            elif "W" not in flags:
                ro_ranges.append((lo, hi, name, flags))
            elif bind_now and any(lo >= rlo and hi <= rhi for rlo, rhi in relro_ranges):
                ro_ranges.append((lo, hi, name, flags + "+RELRO_NOW"))
            else:
                rw_ranges.append((lo, hi, name, flags))
    except Exception:
        pass

    return {
        "bind_now": bind_now,
        "got_ranges": got_ranges,
        "ro_ranges": ro_ranges,
        "rw_ranges": rw_ranges,
    }


def classify_rip_target(ops: str, sec_info: dict) -> str:
    # Return 'got', 'rodata', or 'dynamic' for a *disp(%rip) operand.
    if "@plt" in ops or "_GLOBAL_OFFSET_TABLE_" in ops:
        return "got"
    m = COMMENT_ADDR.search(ops)
    if not m:
        return "dynamic"
    taddr = int(m.group(1), 16)
    if taddr == 0:
        return "dynamic"
    for lo, hi, _name, _fl in sec_info["got_ranges"]:
        if lo <= taddr < hi:
            return "got"
    for lo, hi, _name, _fl in sec_info["ro_ranges"]:
        if lo <= taddr < hi:
            return "rodata"
    return "dynamic"


def strip_x86_prefixes(rest: str):
    parts = rest.strip().split(None, 1)
    while parts:
        tok = parts[0].lower()
        if tok in X86_PREFIXES or tok == "rex" or tok.startswith("rex."):
            if len(parts) == 1:
                return tok, ""
            parts = parts[1].strip().split(None, 1)
        else:
            mnem = tok
            ops = parts[1].strip() if len(parts) > 1 else ""
            return mnem, ops
    return "", ""



SWITCH_LEA_RE = re.compile(r"\(%rip\),\s*(%[a-z0-9]+)\b")
SWITCH_MOVSLQ_RE = re.compile(r"^\((%[a-z0-9]+),%[a-z0-9]+,4\),\s*(%[a-z0-9]+)$")
SWITCH_ADD_RE = re.compile(r"^(%[a-z0-9]+),\s*(%[a-z0-9]+)$")
NONPIC_RO_SWITCH_RE = re.compile(r"^\*0x([0-9a-fA-F]+)\(,%[a-z0-9]+,8\)$")


def is_verified_rodata_switch_jmp(ops: str, fn_insns: list[dict], sec_info: dict) -> bool:
    # Non-PIC switch table: jmp *0xADDR(,%reg,8) where ADDR is inside non-writable .rodata (or .rodata reloc)
    m_np = NONPIC_RO_SWITCH_RE.match(ops)
    if m_np:
        taddr = int(m_np.group(1), 16)
        if taddr != 0 and any(lo <= taddr < hi for lo, hi, _n, _f in sec_info["ro_ranges"]):
            return True
    # PIC switch table:
    #   lea disp(%rip), %rbase   [target in .rodata OR reloc R_X86_64_PC32:.rodata* (may be hoisted in loop)]
    #   movslq (%rbase,%ridx,4), %roff
    #   add %rbase, %roff  (or add %roff, %rbase)
    #   (notrack) jmp *%rdst
    if not ops.startswith("*%") or len(fn_insns) < 3:
        return False
    rdst = ops[1:].split()[0].strip()
    near = fn_insns[-32:]
    add_idx = None
    rsrc = None
    for k in range(len(near) - 1, -1, -1):
        if near[k]["mnemonic"] in ("add", "addq"):
            m_add = SWITCH_ADD_RE.match(near[k]["operands"])
            if m_add and m_add.group(2) == rdst:
                add_idx = k
                rsrc = m_add.group(1)
                break
    if add_idx is None:
        return False
    # Look for movslq (%rbase,%ridx,4), %roff in near[:add_idx]
    rbase_cand = None
    for ins in reversed(near[:add_idx]):
        if ins["mnemonic"] in ("movslq", "movsxd"):
            m_ms = SWITCH_MOVSLQ_RE.match(ins["operands"])
            if m_ms and m_ms.group(1) in (rdst, rsrc):
                rbase_cand = m_ms.group(1)
                break
    if not rbase_cand:
        return False
    # T7: Check that within the straight-line basic block leading to movslq, rbase_cand is not
    # overwritten by a non-.rodata instruction, and that fn_insns defines rbase_cand via .rodata lea!
    movslq_pos = None
    for k in range(add_idx - 1, -1, -1):
        if near[k]["mnemonic"] in ("movslq", "movsxd"):
            m_ms = SWITCH_MOVSLQ_RE.match(near[k]["operands"])
            if m_ms and m_ms.group(1) == rbase_cand:
                movslq_pos = k
                break
    if movslq_pos is not None:
        for ins in reversed(near[:movslq_pos]):
            mn = ins["mnemonic"]
            if mn.startswith("j") or mn in ("ret", "retq"):
                break
            ops_i = ins["operands"]
            if mn in ("lea", "leaq"):
                m_lea = SWITCH_LEA_RE.search(ops_i)
                if m_lea and m_lea.group(1) == rbase_cand:
                    rel = ins.get("reloc", "")
                    return (".rodata" in rel or classify_rip_target(ops_i, sec_info) == "rodata")
            # Reject if straight-line block overwrites rbase_cand as destination register before movslq!
            if re.search(rf",\s*{re.escape(rbase_cand)}$", ops_i):
                return False
    for ins in reversed(fn_insns[:-1] if len(fn_insns) > 1 else fn_insns):
        ops_i = ins["operands"]
        if ins["mnemonic"] in ("lea", "leaq"):
            m_lea = SWITCH_LEA_RE.search(ops_i)
            if m_lea and m_lea.group(1) == rbase_cand:
                rel = ins.get("reloc", "")
                if ".rodata" in rel or classify_rip_target(ops_i, sec_info) == "rodata":
                    return True
    return False


def is_crt_jmp(fn_name: str, rec: dict, binary_is_exec_or_so: bool, fn_start_addr: str = "0x0") -> bool:
    base = fn_name.split("@")[0].split(".")[0]
    if base in CRT_STARTUP_FNS:
        return True
    if binary_is_exec_or_so and fn_name == ".text" and rec["bytes"].lower() == "ff e0":
        try:
            if (int(rec["addr"], 16) - int(fn_start_addr, 16)) < 0x250:
                return True
        except ValueError:
            pass
    return False


def analyze_binary(binary_path: str, functions=None):
    sec_info = parse_elf_sections(binary_path)
    binary_is_exec_or_so = bool(sec_info["got_ranges"])
    cmd = ["objdump", "-d", "-r", binary_path]
    out = subprocess.check_output(cmd, text=True, errors="replace")
    want = set(functions) if functions else None

    results = {}
    cur_fn = None
    last_insn = None
    recent_insns = []

    for raw in out.splitlines():
        m_fn = FUNC_HDR.match(raw)
        if m_fn:
            addr, name = m_fn.group(1), m_fn.group(2)
            base_name = name.split("@")[0].split(".")[0]
            if base_name.startswith("__x86_indirect_thunk") or base_name.startswith("__x86_return_thunk"):
                cur_fn = None
                last_insn = None
                continue
            if want is None or name in want or base_name in want:
                cur_fn = name
                results[cur_fn] = {
                    "address": "0x" + addr,
                    "insn_count": 0,
                    "dynamic_indirect_calls": [],
                    "rodata_const_indirect_calls": [],
                    "fixed_plt_got_calls": [],
                    "direct_calls": [],
                    "dynamic_indirect_jmps": [],
                    "crt_startup_indirect_jmps": [],
                    "rodata_const_indirect_jmps": [],
                    "rodata_switch_jmps": [],
                    "trap_insns": [],
                    "stack_chk_calls": [],
                }
            else:
                cur_fn = None
            last_insn = None
            recent_insns = []
            continue

        if cur_fn is None:
            continue

        m_rel = RELOC_LINE.match(raw)
        if m_rel and last_insn is not None:
            rtype, sym = m_rel.group(1), m_rel.group(2)
            last_insn["reloc"] = f"{rtype}:{sym}"
            mnem = last_insn["mnemonic"]
            if "__x86_indirect_thunk" in sym:
                for bucket in ("direct_calls", "fixed_plt_got_calls", "rodata_const_indirect_calls"):
                    if last_insn in results[cur_fn][bucket]:
                        results[cur_fn][bucket].remove(last_insn)
                if mnem in ("jmp", "jmpq", "ljmp"):
                    if last_insn not in results[cur_fn]["dynamic_indirect_jmps"]:
                        results[cur_fn]["dynamic_indirect_jmps"].append(last_insn)
                else:
                    if last_insn not in results[cur_fn]["dynamic_indirect_calls"]:
                        results[cur_fn]["dynamic_indirect_calls"].append(last_insn)
            elif "GOTPCREL" in rtype:
                if last_insn in results[cur_fn]["dynamic_indirect_calls"]:
                    results[cur_fn]["dynamic_indirect_calls"].remove(last_insn)
                    results[cur_fn]["fixed_plt_got_calls"].append(last_insn)
                elif last_insn in results[cur_fn]["dynamic_indirect_jmps"]:
                    results[cur_fn]["dynamic_indirect_jmps"].remove(last_insn)
            elif ".rodata" in sym and last_insn in results[cur_fn]["dynamic_indirect_jmps"] and NONPIC_RO_SWITCH_RE.match(last_insn["operands"]):
                results[cur_fn]["dynamic_indirect_jmps"].remove(last_insn)
                results[cur_fn]["rodata_switch_jmps"].append(last_insn)
            elif "__stack_chk_fail" in sym:
                if last_insn not in results[cur_fn]["stack_chk_calls"]:
                    results[cur_fn]["stack_chk_calls"].append(last_insn)
            continue

        m_in = RAW_INSN_LINE.match(raw)
        if not m_in:
            continue

        iaddr = "0x" + m_in.group(1)
        ibytes = m_in.group(2).strip()
        mnem, ops = strip_x86_prefixes(m_in.group(3))
        if not mnem:
            continue

        rec = {"addr": iaddr, "bytes": ibytes, "mnemonic": mnem, "operands": ops}
        results[cur_fn]["insn_count"] += 1
        last_insn = rec
        prior_insns = list(recent_insns)
        recent_insns.append(rec)

        if mnem in ("ud2", "int3", "hlt", "ud0", "ud1"):
            results[cur_fn]["trap_insns"].append(rec)
        elif mnem in ("call", "callq", "lcall"):
            if "__stack_chk_fail" in ops:
                results[cur_fn]["stack_chk_calls"].append(rec)
            if "__x86_indirect_thunk" in ops:
                results[cur_fn]["dynamic_indirect_calls"].append(rec)
            elif ops.startswith("*"):
                if "(%rip)" in ops:
                    kind = classify_rip_target(ops, sec_info)
                    if kind == "got":
                        results[cur_fn]["fixed_plt_got_calls"].append(rec)
                    elif kind == "rodata":
                        results[cur_fn]["rodata_const_indirect_calls"].append(rec)
                    else:
                        results[cur_fn]["dynamic_indirect_calls"].append(rec)
                else:
                    results[cur_fn]["dynamic_indirect_calls"].append(rec)
            else:
                results[cur_fn]["direct_calls"].append(rec)
        elif mnem in ("jmp", "jmpq", "ljmp"):
            if "__x86_indirect_thunk" in ops:
                results[cur_fn]["dynamic_indirect_jmps"].append(rec)
            elif ops.startswith("*"):
                if "(%rip)" in ops:
                    kind = classify_rip_target(ops, sec_info)
                    if kind == "got":
                        pass
                    elif kind == "rodata":
                        results[cur_fn]["rodata_const_indirect_jmps"].append(rec)
                    else:
                        results[cur_fn]["dynamic_indirect_jmps"].append(rec)
                else:
                    if is_crt_jmp(cur_fn, rec, binary_is_exec_or_so, results[cur_fn]["address"]) and want is None:
                        results[cur_fn]["crt_startup_indirect_jmps"].append(rec)
                    elif is_verified_rodata_switch_jmp(ops, prior_insns, sec_info):
                        results[cur_fn]["rodata_switch_jmps"].append(rec)
                    else:
                        results[cur_fn]["dynamic_indirect_jmps"].append(rec)

    return {
        "binary": str(Path(binary_path).resolve()),
        "functions_requested": sorted(want) if want else "ALL",
        "functions_found": len(results),
        "functions": results,
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("binary")
    ap.add_argument("--fn", action="append", default=[], help="Function name(s) to inspect")
    ap.add_argument("--assert-zero-indirect-calls", action="store_true")
    ap.add_argument("--allow-switch-jmps", action="store_true")
    ap.add_argument("--allow-missing", action="store_true", help="Allow requested --fn names inlined away by compiler")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()

    res = analyze_binary(args.binary, args.fn or None)
    missing_fns = []
    if args.fn:
        found_keys = set(res["functions"].keys())
        found_bases = {k.split("@")[0].split(".")[0] for k in found_keys}
        for req_fn in args.fn:
            req_base = req_fn.split("@")[0].split(".")[0]
            if req_fn not in found_keys and req_base not in found_bases:
                missing_fns.append(req_fn)
    res["missing_requested_functions"] = missing_fns
    if args.json:
        print(json.dumps(res, indent=2))
    else:
        print(f"ELF CFG Report: {res['binary']} (matched {res['functions_found']} functions)")
        for fn, d in res["functions"].items():
            print(
                f"  - {fn} @ {d['address']}: insns={d['insn_count']} "
                f"dyn_indirect_calls={len(d['dynamic_indirect_calls'])} "
                f"rodata_const_calls={len(d['rodata_const_indirect_calls'])} "
                f"dyn_indirect_jmps={len(d['dynamic_indirect_jmps'])} "
                f"traps={len(d['trap_insns'])} stack_chk={len(d['stack_chk_calls'])}"
            )
            for ic in d["dynamic_indirect_calls"]:
                print(f"      [INDIRECT_CALL] {ic['addr']}: {ic['mnemonic']} {ic['operands']} {ic.get('reloc','')}")
            for ij in d["dynamic_indirect_jmps"]:
                print(f"      [INDIRECT_JMP]  {ij['addr']}: {ij['mnemonic']} {ij['operands']} {ij.get('reloc','')}")

    if args.fn and (res["functions_found"] == 0 or (missing_fns and not args.allow_missing)):
        print(f"ERROR: missing requested functions in {args.binary}: {missing_fns}", file=sys.stderr)
        return 2
    if args.assert_zero_indirect_calls:
        bad_calls = [
            (fn, d["dynamic_indirect_calls"])
            for fn, d in res["functions"].items()
            if d["dynamic_indirect_calls"]
        ]
        bad_jmps = []
        if not args.allow_switch_jmps:
            bad_jmps = [
                (fn, d["dynamic_indirect_jmps"])
                for fn, d in res["functions"].items()
                if d["dynamic_indirect_jmps"]
            ]
        if bad_calls or bad_jmps:
            if bad_calls:
                print(f"FAIL: found dynamic indirect calls in {[x[0] for x in bad_calls]}", file=sys.stderr)
            if bad_jmps:
                print(f"FAIL: found dynamic indirect jmps in {[x[0] for x in bad_jmps]}", file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
