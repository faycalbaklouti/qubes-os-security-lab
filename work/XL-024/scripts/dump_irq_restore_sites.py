import subprocess, re

def dump_all_sites(path, outpath):
    p = subprocess.Popen(["objdump", "-d", "-l", "--no-show-raw-insn", path], stdout=subprocess.PIPE, text=True, errors="replace")
    fn = None; src = None; cur = []; funcs = {}
    func_re = re.compile(r"^[0-9a-f]+ <([^>]+)>:")
    insn_re = re.compile(r"^\s*([0-9a-f]+):\s+(.+)$")
    src_re = re.compile(r"^(/[^:]+:\d+.*)$")
    for raw in p.stdout:
        line = raw.rstrip("\n")
        m = func_re.match(line)
        if m:
            if fn and cur: funcs[fn] = cur
            fn = m.group(1); cur = []; src = None; continue
        if not fn: continue
        ms = src_re.match(line)
        if ms: src = ms.group(1); continue
        mi = insn_re.match(line)
        if mi: cur.append((mi.group(1), mi.group(2).strip(), src))
    if fn and cur: funcs[fn] = cur
    p.wait()

    out = []
    idx = 0
    for fn, insns in funcs.items():
        n = len(insns)
        for i in range(n - 3):
            if (insns[i][1] in ("pushf", "pushfq")
                and "and" in insns[i+1][1] and "(%rsp)" in insns[i+1][1]
                and "or" in insns[i+2][1] and "(%rsp)" in insns[i+2][1]
                and insns[i+3][1] in ("popf", "popfq")):
                idx += 1
                out.append(f"=== SITE {idx}: {fn} @ {insns[i][0]} (src={insns[i][2]}) ===")
                for k in range(max(0, i-14), min(n, i+16)):
                    mark = ">>>" if i <= k <= i+3 else "   "
                    out.append(f"{mark} {insns[k][0]}: {insns[k][1]:46s} # {insns[k][2]}")
                out.append("")
    with open(outpath, "w") as f:
        f.write("\n".join(out) + "\n")
    print(f"{outpath}: {idx} sites")

dump_all_sites("/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r44/xen/xen-syms", "/tmp/xl024_r44_all72.txt")
dump_all_sites("/srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/work/build-r43/xen/xen-syms", "/tmp/xl024_r43_all73.txt")
