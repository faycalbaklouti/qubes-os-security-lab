
import sys, re
p = sys.argv[1]; marks = [float(x) for x in sys.argv[2:]]
blocks = re.split(r"(?m)^=== ", open(p, errors="replace").read())
samples = []
for b in blocks:
    m = re.match(r"(\d+\.\d+) (\S*)\n", b)
    if m:
        samples.append((float(m.group(1)), m.group(2), b))
print(p.split("/")[-1], "samples:", len(samples), "first", samples[0][0] if samples else None, "last", samples[-1][0] if samples else None)
for mk in marks:
    near = [s for s in samples if s[0] >= mk]
    if not near:
        continue
    t, cs, b = near[0]
    lines = b.split("\n")
    print("--- sample at %.1f (clocksource %s), first at or after %.0f" % (t, cs, mk))
    for l in lines[1:13]:
        print("   " + l[:140])
