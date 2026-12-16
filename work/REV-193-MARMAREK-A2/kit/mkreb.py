#!/usr/bin/env python3
"""Build t193reb.sh from t193a2.sh (run 1): same setup, cleanup and restore, only the rewritten build."""
import re

KIT = "/srv/lanes/REV-193-MARMAREK-A2/kit"
src = open(f"{KIT}/t193a2.sh").read()
cut = src.index("DELAYS=0,500,1000,2000,3000,5000,10000\nfor b in")
head = src[:cut]
head = re.sub(r"^# t193a2\.sh:.*?(?=^set -u)", "", head, flags=re.S | re.M)
for old, new in [
    ("rmfinal", "rmre"),
    ("VM=e2e-r193a2-gui", "VM=e2e-r193re-gui"),
    ("S=$R/shots;", "S=$R/shots-reb;"),
    ("T=/var/tmp/rev193a2", "T=/var/tmp/rev193reb"),
    ("t193a2.log", "t193reb.log"),
    ("T193A2-DONE", "T193REB-DONE"),
    ("flock -w 1800", "flock -w 5400"),
    ("t193a2.sh", "t193reb.sh"),
    ("(rmmain, rmre)", "(rmre)"),
]:
    head = head.replace(old, new)
header = """#!/bin/bash
# t193reb.sh: qubes-gui-daemon#193 on perf3bm, the rewritten commit (rpms/rmre, tagged "final" in the logs), with
#   the screen kept awake: xfwm4, 5 minimized, 105 race and 5 reuse tries; then stock restored and checked again.
#   Setup, cleanup and restore are those of t193a2.sh (run 1, which tested stock and main on the same host).
"""
head = header + head[len("#!/bin/bash\n"):]
tail = r'''DELAYS=0,500,1000,2000,3000,5000,10000
echo; echo "######## final ($(cat $R/rpms/rmre/BUILT 2>/dev/null))"
sl "SWAP rmre (final)"
pset rmre
stubmode
python3 $R/m193a2.py $VM $D final $S 5 15 $DELAYS $R/logs/guid-reb-final.log 5

echo; echo "######## stock-again (stock packages restored after the run)"
restore
pkgs
stubmode
python3 $R/m193a2.py $VM $D stock-again - 5 15 1000,3000 $R/logs/guid-reb-stock-again.log 0
'''
open(f"{KIT}/t193reb.sh", "w").write(head + tail)
