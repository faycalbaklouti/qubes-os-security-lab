
import os, glob

base = "/srv/qubes-lab/runs/completion-20261212/EXP-U54-BSD-GUESTS-ver/work/qubes-bsd-guests/openbsd/kernel-patches"
for pat in ["0016-*", "0018-*", "0021-*", "0022-*", "0023-*", "0029-*"]:
    for fn in sorted(glob.glob(os.path.join(base, pat))):
        print("================ " + os.path.basename(fn) + " ================")
        with open(fn) as f:
            txt = f.read()
        print(txt[:3500])
        if len(txt) > 3500:
            print(f"... [truncated {len(txt)} bytes total]")

