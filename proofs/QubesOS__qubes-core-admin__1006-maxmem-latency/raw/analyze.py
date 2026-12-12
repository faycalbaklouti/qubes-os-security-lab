#!/usr/bin/python3
"""analyze.py LOGDIR TAG...: for each raise, when did dom0 write hotplug-max, when did the next
memory/meminfo event (any domain) arrive, when did qmemman's first do_balance() after the raise
run and what did it decide, and when did the raised qube's target pass the old maximum.
Also: meminfo events per second in the 10 s before the raise."""
import re
import sys

logdir = sys.argv[1]
OLD_KB = 2000 * 1024
print("%-9s %8s %9s %9s %9s %9s %8s  %s" % (
    "tag", "hp_write", "next_mi", "1st_bal", "lock_wait", "target>", "mi/s", "first balance decision"))
for tag in sys.argv[2:]:
    ev = []
    for line in open("%s/rec-%s.txt" % (logdir, tag), encoding="ascii"):
        p = line.split()
        if len(p) >= 4 and p[0] == "E":
            ev.append((float(p[1]), p[2], p[3]))
    hp = [e for e in ev if e[1].endswith("/memory/hotplug-max") and e[2] != "None" and int(e[2]) > OLD_KB]
    t_hp, dom = hp[0][0], hp[0][1].split("/")[3]
    mi_after = [e[0] for e in ev if e[1].endswith("/memory/meminfo") and e[0] > t_hp]
    mi_before = [e[0] for e in ev if e[1].endswith("/memory/meminfo") and t_hp - 10 <= e[0] < t_hp]
    rate = len(mi_before) / max(0.1, (t_hp - ev[0][0]) if t_hp - ev[0][0] < 10 else 10)
    tg = [e[0] for e in ev if e[1] == "/local/domain/%s/memory/target" % dom and e[2] != "None"
          and int(e[2]) + 16 * 1024 > OLD_KB and e[0] > t_hp]
    jl = []
    for line in open("%s/journal-%s.txt" % (logdir, tag), encoding="utf-8", errors="replace"):
        m = re.match(r"\[\s*([\d.]+)\]", line)
        if m:
            jl.append((float(m.group(1)), line.split("]: ", 1)[-1].rstrip()))
    bal = [i for i, (t, s) in enumerate(jl) if t > t_hp and "do_balance()" in s]
    dec = "-"
    t_bal = None
    lock = ""
    if bal:
        i = bal[0]
        t_bal = jl[i][0]
        for t, s in jl[i + 1:i + 80]:
            if "do_balance()" in s:
                break
            if "below pref" in s:
                dec = "urgent (below pref)"; break
            if "postponed" in s:
                dec = "postponed"; break
            if "significant return False" in s:
                dec = "not significant"; break
            if "mem-set domain" in s:
                dec = "balanced (" + s.split("mem-set ")[1][:40] + ")"; break
        # a VM start holding GLOBAL_LOCK between the raise and the first balance
        starts = [t for t, s in jl if "do_balloon(mem_size" in s and t_hp - 0.5 < t < t_bal]
        if starts:
            disc = [t for t, s in jl if "client disconnected" in s and t > starts[0]]
            lock = "%.2f" % ((disc[0] if disc else t_bal) - max(starts[0], t_hp))
    print("%-9s %8s %9s %9s %9s %9s %8.1f  %s" % (
        tag, "0.000",
        "%+.3f" % (mi_after[0] - t_hp) if mi_after else "-",
        "%+.3f" % (t_bal - t_hp) if t_bal else "-",
        lock or "-",
        "%+.3f" % (tg[0] - t_hp) if tg else "never",
        rate, dec))
