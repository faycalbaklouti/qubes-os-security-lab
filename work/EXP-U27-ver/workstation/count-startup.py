
import os, re, glob
P = "/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver/finding-02/proof"
def events(d):
    return [(float(l.split(" ", 2)[0]), l.rstrip("\n").split(" ", 2)[2]) for l in open(d + "/events.log", errors="replace") if len(l.split(" ", 2)) == 3]
def arrivals(d):
    out = []
    for line in open(d + "/arrivals.log", errors="replace"):
        q = line.split()
        try:
            if len(q) >= 10 and q[4] == "udp" and q[6] == "U27V": out.append((float(q[0]), q[8]))
            elif len(q) >= 6 and q[4] == "tcpsyn": out.append((float(q[0]), "tcp77"))
        except ValueError: pass
    return out
rows = []
for d in sorted(glob.glob(P + "/runs/f2-*") + glob.glob(P + "/runs-second-lab/f2-*")):
    ev = events(d)
    lab = "C" if "second-lab" in d else "B"
    name = os.path.basename(d)
    def t(prefix):
        return next((x for x, l in ev if l.startswith(prefix)), None)
    t_down, t_boot, t_ret, t_end = t("shutting the firewall qube down"), t("starting the firewall qube"), t("qvm-start returned"), t("end of the failure window")
    if not (t_down and t_boot and t_ret):
        continue
    mode = [l for _, l in ev if l.startswith("starting the firewall qube")][0]
    mode = "off" if "turned off" in mode else mode.split(":")[-1].strip(" )")
    arr = arrivals(d)
    def cnt(a, b):
        bad = sum(1 for x, k in arr if a <= x < b and k != "ok"); ok = sum(1 for x, k in arr if a <= x < b and k == "ok")
        return bad, ok
    rows.append((name, lab, mode, cnt(t_down, t_boot), cnt(t_boot, t_ret), cnt(t_ret, t_end) if t_end else None))
print("runs with a shutdown and a start of the firewall qube under a sending client:", len(rows))
print("forbidden packets while it shut down, all runs:", sum(r[3][0] for r in rows), "| allowed in that phase:", sum(r[3][1] for r in rows))
print("forbidden packets while it booted (until qvm-start returned), all runs:", sum(r[4][0] for r in rows), "| allowed:", sum(r[4][1] for r in rows))
norm = [r for r in rows if r[2] == "none"]
print("normal starts (no injected failure):", len(norm), [(r[0], r[1]) for r in norm])
print("  forbidden / allowed in the 45 s after qvm-start returned:", [(r[5][0], r[5][1]) for r in norm])
stockfail = [r for r in rows if r[2] == "always" and r[0].split("-")[1] in ("stock", "reverted", "reverted2")]
print("stock files, failing start:", len(stockfail), "runs; forbidden / allowed after qvm-start returned:", [(r[0], r[1], r[5]) for r in stockfail])
fin = [r for r in rows if r[0].split("-")[1] == "final" and r[2] in ("always", "once")]
print("changed files, failing start (always, once):", [(r[0], r[5]) for r in fin])

shipped = [r for r in rows if r[1] == "C" or r[0].split("-")[1] in ("stock", "reverted", "reverted2")]
print("runs with the shipped files:", len(shipped), sorted((r[0], r[1]) for r in shipped))
print("  forbidden packets while the firewall qube shut down:", sum(r[3][0] for r in shipped), "| while it booted:", sum(r[4][0] for r in shipped))
sn = [r for r in shipped if r[2] == "none"]
print("  normal starts with the shipped files:", len(sn), "forbidden / allowed after qvm-start returned:", [r[5] for r in sn])
