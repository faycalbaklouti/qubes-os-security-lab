import subprocess, sys, re
syms = sys.argv[1]
name = sys.argv[2]
nm = subprocess.run(["nm", "-S", "--defined-only", syms], capture_output=True, text=True).stdout.split("\n")
cands = [l for l in nm if l.split()[-1:] and re.fullmatch(re.escape(name) + r"(\.cold)?", l.split()[-1])]
for c in cands:
    addr, size, typ, sym = c.split()
    start = int(addr, 16); end = start + int(size, 16)
    print("== %s %x-%x" % (sym, start, end))
    out = subprocess.run(["objdump", "-dl", "--no-show-raw-insn", "--start-address=%#x" % start, "--stop-address=%#x" % end, syms], capture_output=True, text=True).stdout
    print(out)
