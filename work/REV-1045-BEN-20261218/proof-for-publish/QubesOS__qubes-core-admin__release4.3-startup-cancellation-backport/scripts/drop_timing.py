import re, subprocess, sys
from datetime import datetime
spans = {"B": ("2026-12-18 11:09:58", "2026-12-18 11:23:38"), "K": ("2026-12-18 11:23:41", "2026-12-18 11:41:30"), "C2": ("2026-12-18 11:41:33", "2026-12-18 11:54:34")}
for arm, (a, b) in spans.items():
    out = subprocess.run(["journalctl", "-u", "qubesd", "--since", a, "--until", b, "--no-pager", "-o", "short-iso-precise"], capture_output=True, text=True).stdout
    drop = {}
    for line in out.splitlines():
        ts = line.split()[0][:26]
        m = re.search(r"Removing excess qube\(s\) from preloaded list because there may be absent qubes: '(disp\d+)'", line)
        if m:
            drop[m.group(1)] = ts
        m = re.search(r"vm\.(disp\d+): Removing volume root", line)
        if m and m.group(1) in drop:
            t0 = datetime.fromisoformat(drop.pop(m.group(1)))
            t1 = datetime.fromisoformat(ts)
            print(f"{arm} {m.group(1)} dropped {t0.time()} removed {t1.time()} after {(t1 - t0).total_seconds():.2f} s")
    for d, ts in drop.items():
        print(f"{arm} {d} dropped {ts} not removed by qubesd in this arm")
