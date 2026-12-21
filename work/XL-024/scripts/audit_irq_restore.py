#!/usr/bin/env python3
import re
import subprocess
import sys
from collections import Counter


def parse_src(src_text):
    if not src_text:
        return None, None
    m = re.match(r"^(.+):(\d+)", src_text)
    if not m:
        return None, None
    return m.group(1), int(m.group(2))


def is_nonstack_mem(asm):
    parts = asm.split()
    if not parts:
        return False
    op = parts[0]
    if op in (
        "nop", "nopl", "nopw", "ret", "retq", "push", "pop", "pushq", "popq",
        "lea", "leaq", "jmp", "jmpq", "call", "callq", "ud2", "endbr64",
    ):
        return False
    if "(" not in asm and "%gs:" not in asm and "%fs:" not in asm:
        return False
    if re.search(r"\(%rsp\)|\(%rbp\)", asm) and not re.search(r"%gs:|%fs:|%rip", asm):
        return False
    return True


def is_store(asm):
    parts = asm.split(None, 1)
    if len(parts) < 2:
        return False
    op, ops = parts[0], parts[1]
    if op.startswith(("cmp", "test", "lea", "prefetch", "call", "jmp", "j")):
        return False
    depth = 0
    cur = []
    args = []
    for ch in ops:
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
        elif ch == "," and depth == 0:
            args.append("".join(cur).strip())
            cur = []
            continue
        cur.append(ch)
    if cur:
        args.append("".join(cur).strip())
    if not args:
        return False
    dst = args[-1]
    return "(" in dst or "%gs:" in dst or "%fs:" in dst


def audit_binary(path, label):
    print(f"=== Auditing {label}: {path} ===")
    proc = subprocess.Popen(
        ["objdump", "-d", "-l", "--no-show-raw-insn", path],
        stdout=subprocess.PIPE,
        text=True,
        errors="replace",
    )

    func = None
    cur_src = None
    funcs_insns = {}
    cur_list = []

    func_re = re.compile(r"^[0-9a-f]+ <([^>]+)>:")
    insn_re = re.compile(r"^\s*([0-9a-f]+):\s+(.+)$")
    src_re = re.compile(r"^(/[^:]+:\d+(?: \(discriminator \d+\))?)$")

    for raw in proc.stdout:
        line = raw.rstrip("\n")
        m = func_re.match(line)
        if m:
            if func is not None and cur_list:
                funcs_insns[func] = cur_list
            func = m.group(1)
            cur_list = []
            cur_src = None
            continue
        if func is None:
            continue
        ms = src_re.match(line)
        if ms:
            cur_src = ms.group(1)
            continue
        mi = insn_re.match(line)
        if mi:
            cur_list.append((mi.group(1), mi.group(2).strip(), cur_src))
    if func is not None and cur_list:
        funcs_insns[func] = cur_list
    proc.wait()

    sites = []
    other_popf = []
    patterns = Counter()
    total_popf = 0

    for fn, insns in funcs_insns.items():
        n = len(insns)
        for i in range(n):
            if insns[i][1] in ("popf", "popfq"):
                total_popf += 1
                if (
                    i >= 3
                    and insns[i - 3][1] in ("pushf", "pushfq")
                    and "and" in insns[i - 2][1]
                    and "(%rsp)" in insns[i - 2][1]
                    and "or" in insns[i - 1][1]
                    and "(%rsp)" in insns[i - 1][1]
                ):
                    sites.append((fn, i - 3, insns))
                    patterns["local_irq_restore"] += 1
                else:
                    prev = " ; ".join(x[1].split()[0] for x in insns[max(0, i - 3) : i + 1])
                    patterns[prev] += 1
                    other_popf.append((fn, i, insns))

    print(f"Total functions disassembled: {len(funcs_insns)}")
    print(f"Total popf/popfq instructions in binary: {total_popf}")
    print(f"Total local_irq_restore() sites found: {len(sites)}")
    for k, v in patterns.most_common():
        print(f"  pattern {v:4d}: {k}")

    suspicious_line_inversion = []
    all_line_inversions_any = []
    post_popf_mem_ops = []

    for fn, i, insns in sites:
        caller_file, caller_line = None, None
        for k in range(i, max(-1, i - 25), -1):
            f, l = parse_src(insns[k][2])
            if f and not f.endswith("asm/system.h"):
                caller_file, caller_line = f, l
                break

        after_mem = []
        line_inv = []
        any_inv = []
        for k in range(i + 4, min(len(insns), i + 40)):
            a_addr, a_asm, a_src = insns[k]
            op = a_asm.split()[0] if a_asm.split() else ""
            if op in ("ret", "retq", "jmp", "jmpq", "ud2"):
                break
            af, al = parse_src(a_src)
            is_inv = (
                caller_file
                and af == caller_file
                and al is not None
                and caller_line is not None
                and al < caller_line
            )
            if is_nonstack_mem(a_asm):
                kind = "STORE" if is_store(a_asm) else "LOAD"
                after_mem.append((k - (i + 3), a_addr, a_asm, a_src, kind))
                if is_inv:
                    line_inv.append((k - (i + 3), a_addr, a_asm, a_src, kind))
            if is_inv and op not in ("nop", "nopl", "nopw", "jmp", "jmpq", "ret", "retq"):
                any_inv.append((k - (i + 3), a_addr, a_asm, a_src))
            if op.startswith("call") or (op.startswith("j") and op != "jmp"):
                break

        if line_inv:
            suspicious_line_inversion.append((fn, i, insns, caller_file, caller_line, line_inv))
        if any_inv:
            all_line_inversions_any.append((fn, i, insns, caller_file, caller_line, any_inv))
        if after_mem:
            post_popf_mem_ops.append((fn, i, insns, caller_file, caller_line, after_mem))

    print(f"\nSites with non-stack mem ops after popfq (before branch/call/ret): {len(post_popf_mem_ops)}")
    print(f"Sites with non-stack mem DWARF line inversion after popfq: {len(suspicious_line_inversion)}")
    print(f"Sites with ANY DWARF line inversion after popfq: {len(all_line_inversions_any)}")

    if suspicious_line_inversion:
        print("\n=== CANDIDATES WITH NON-STACK MEM DWARF LINE INVERSION AFTER popfq ===")
        for fn, i, insns, cf, cl, _ in suspicious_line_inversion:
            print(f"\n--- {fn} @ {insns[i][0]} (caller={cf}:{cl}) ---")
            for k in range(max(0, i - 10), min(len(insns), i + 20)):
                mark = ">>>" if i <= k <= i + 3 else "   "
                print(f"{mark} {insns[k][0]}: {insns[k][1]:46s} # {insns[k][2]}")

    extra_inv = [x for x in all_line_inversions_any if x[0] not in {y[0] for y in suspicious_line_inversion}]
    if extra_inv:
        print(f"\n=== EXTRA SITES WITH NON-MEM/STACK DWARF LINE INVERSION ({len(extra_inv)}) ===")
        for fn, i, insns, cf, cl, inv in extra_inv:
            print(f"\n--- {fn} @ {insns[i][0]} (caller={cf}:{cl}) ---")
            for k in range(max(0, i - 8), min(len(insns), i + 14)):
                mark = ">>>" if i <= k <= i + 3 else "   "
                print(f"{mark} {insns[k][0]}: {insns[k][1]:46s} # {insns[k][2]}")

    store_sites = [x for x in post_popf_mem_ops if any(m[4] == "STORE" for m in x[5])]
    print(f"\n=== ALL SITES WITH NON-STACK STORES IMMEDIATELY AFTER popfq ({len(store_sites)}) ===")
    for fn, i, insns, cf, cl, _ in store_sites:
        print(f"\n--- {fn} @ {insns[i][0]} (caller={cf}:{cl}) ---")
        for k in range(max(0, i - 10), min(len(insns), i + 18)):
            mark = ">>>" if i <= k <= i + 3 else "   "
            print(f"{mark} {insns[k][0]}: {insns[k][1]:46s} # {insns[k][2]}")

    load_only = [x for x in post_popf_mem_ops if not any(m[4] == "STORE" for m in x[5])]
    print(f"\n=== ALL SITES WITH NON-STACK LOADS IMMEDIATELY AFTER popfq ({len(load_only)}) ===")
    for fn, i, insns, cf, cl, am in load_only:
        summary = "; ".join(f"+{m[0]} {m[2]} [{m[3]}]" for m in am)
        print(f"  {fn} @ {insns[i][0]} (caller={cf}:{cl}): {summary}")

    if other_popf:
        print(f"\n=== NON-local_irq_restore popf/popfq SITES ({len(other_popf)}) ===")
        for fn, i, insns in other_popf:
            print(f"  {fn} @ {insns[i][0]}: {insns[i][2]} | prev={[x[1] for x in insns[max(0,i-3):i+1]]}")


if __name__ == "__main__":
    audit_binary(sys.argv[1], sys.argv[2])
