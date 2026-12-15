
import sys, collections
for d in sys.argv[1:]:
    res = None
    for line in open(d + "/tick.log"):
        if "RESUMED" in line: res = float(line.split()[0])
    per = collections.Counter()
    for line in open(d + "/arrivals.log", errors="replace"):
        q = line.split()
        if len(q) >= 10 and q[4] == "udp" and q[6] == "U27V" and q[8] == "ok":
            per[int((float(q[0]) - res) // 20)] += 1
    print(d.split("/")[-1], "allowed-flow packets per 20 s, bucket start relative to the wake-up:", " ".join("%d:%d" % (k * 20, per[k]) for k in sorted(per)))
