
import sys, os, datetime
for d in sys.argv[1:]:
    ev = [(float(l.split(" ", 2)[0]), l.rstrip("\n").split(" ", 2)[2]) for l in open(d + "/events.log")]
    t_end = [t for t, l in ev if l.startswith("end of the failure window")][0]
    t_rep = [t for t, l in ev if l.startswith("repaired")][0]
    bad = []
    for line in open(d + "/arrivals.log", errors="replace"):
        q = line.split()
        try:
            t = float(q[0])
        except (ValueError, IndexError):
            continue
        if t_end <= t < t_rep and ((len(q) >= 10 and q[4] == "udp" and q[8] in ("f77", "f78")) or (len(q) >= 6 and q[4] == "tcpsyn")):
            bad.append((t, q[1], q[8] if q[4] == "udp" else "syn"))
    print(os.path.basename(d), "forbidden packets in the repair step:", len(bad))
    for t, vt, k in bad:
        print("   dom0 stamp %s UTC (upstream qube clock %s) %s" % (datetime.datetime.utcfromtimestamp(t).strftime("%H:%M:%S.%f")[:-3], vt, k))
    for line in open(d + "/fw-state-after-repair.txt", errors="replace"):
        if "Stopping qubes-firewall" in line or "Started qubes-firewall" in line or "Stopped qubes-firewall" in line:
            print("   journal:", line.strip()[:120])
