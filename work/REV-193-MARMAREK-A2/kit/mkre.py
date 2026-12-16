#!/usr/bin/env python3
"""Build t193re.sh from t193a2c.sh: same setup, cleanup and restore, new test sequence for the rewritten build."""
import re

KIT = "/srv/lanes/REV-193-MARMAREK-A2/kit"
src = open(f"{KIT}/t193a2c.sh").read()
cut = src.index("for b in rmmain:main rmfinal:final; do")
head = src[:cut]
head = re.sub(r"^# t193a2c\.sh:.*?(?=^set -u)", "", head, flags=re.S | re.M)
for old, new in [
    ("rmfinal", "rmre"),
    ("VM=${VM:-untrusted-test}", "VM=${VM:-test-qube}"),
    ("shots-c", "shots-re"),
    ("rev193a2c", "rev193re"),
    ("t193a2c.log", "t193re.log"),
    ("T193A2C-DONE", "T193RE-DONE"),
    ("t193a2c.sh", "t193re.sh mk193b.py"),
    ("qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid)",
     "qvm-prefs -s $VM qrexec_timeout 600\n"
     "qvm-start -q $VM || { echo \"   qvm-start $VM failed: stop\"; exit 3; }\n"
     "D=$(qvm-prefs $VM xid)"),
]:
    head = head.replace(old, new)
header = """#!/bin/bash
# t193re.sh: qubes-gui-daemon#193, live run of the rewritten commit (rpms/rmre, tagged "final" in the logs):
#   xfwm4: main (one minimized try for the screenshots, 5 quick tries); this build (5 minimized tries, the first
#   with screenshots, 105 race tries, 5 reuse and 5 quick tries); the must-keep list with the qube's own agent on
#   this build; main again (5 minimized, 30 race, 5 quick tries);
#   i3 in place of xfwm4: this build, 105 race tries; stock restored at the end.
#   Setup, cleanup and restore are those of t193a2c.sh (run 3).
"""
head = header + head[len("#!/bin/bash\n"):]
tail = r'''DELAYS=0,500,1000,2000,3000,5000,10000

echo; echo "######## main ($(cat $R/rpms/rmmain/BUILT 2>/dev/null))"
sl "SWAP rmmain (main)"
pset rmmain
stubmode
M193_TITLE=test-window python3 $R/m193a2.py $VM $D main $S 1 0 0 $R/logs/guid-re-main.log 0 5

echo; echo "######## final ($(cat $R/rpms/rmre/BUILT 2>/dev/null))"
sl "SWAP rmre (final)"
pset rmre
stubmode
M193_TITLE=test-window python3 $R/m193a2.py $VM $D final $S 5 15 $DELAYS $R/logs/guid-re-final.log 5 5

echo; echo "######## final ($(cat $R/rpms/rmre/BUILT 2>/dev/null)), must-keep list"
agentmode
for i in $(seq 1 60); do [ -e /var/run/qubes/guid-running.$D ] && break; sleep 0.5; done
echo "   GUI agent connected: $( [ -e /var/run/qubes/guid-running.$D ] && echo yes || echo no) ($(qvm-run -p --no-gui $VM 'systemctl is-active qubes-gui-agent'))"
sleep 5
python3 $R/mk193b.py $VM final $S
fix_workarea

echo; echo "######## main-again ($(cat $R/rpms/rmmain/BUILT 2>/dev/null)), after the revision"
sl "SWAP rmmain (main-again)"
pset rmmain
stubmode
python3 $R/m193a2.py $VM $D main-again - 5 15 1000,3000 $R/logs/guid-re-main-again.log 0 5

echo; echo "-- i3 in place of xfwm4"
rpm -i $R/i3rpms/libev-4.33-12.fc41.x86_64.rpm $R/i3rpms/xcb-util-xrm-1.3-14.fc41.x86_64.rpm && rpm -i --nodeps $R/i3rpms/i3-4.25.1-1.fc41.x86_64.rpm && echo "   installed: $(rpm -q i3 libev xcb-util-xrm | tr '\n' ' ')"
install -m 0644 $R/i3.conf $T/i3.conf
wm i3 -c $T/i3.conf --replace; echo "   $(i3 --version 2>&1 | head -1)"
echo; echo "######## final-i3 ($(cat $R/rpms/rmre/BUILT 2>/dev/null))"
sl "SWAP rmre (final, i3)"
pset rmre
python3 $R/m193a2.py $VM $D final-i3 - 0 15 $DELAYS $R/logs/guid-re-final-i3.log 0 0
echo "-- back to xfwm4"; wm xfwm4 --replace; fix_workarea
'''
open(f"{KIT}/t193re.sh", "w").write(head + tail)
