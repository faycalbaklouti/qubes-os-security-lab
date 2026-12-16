#!/bin/sh
(cd /srv/lanes/RESUBMIT-V3-ISSUES-qi-7/ISSUE-qubes-issues-11376 && python3 /srv/lanes/council.py --item RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11376 --round 2 --kind prose --repo QubesOS/qubes-issues --author claude-opus-5-5 body.md title.txt > council-r2.out 2>&1; echo "CDONE 11376 rc=$?") &
(cd /srv/lanes/RESUBMIT-V3-ISSUES-qi-7/ISSUE-qubes-issues-11378 && python3 /srv/lanes/council.py --item RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378 --round 2 --kind prose --repo QubesOS/qubes-issues --author claude-opus-5-5 body.md title.txt > council-r2.out 2>&1; echo "CDONE 11378 rc=$?") &
(cd /srv/lanes/RESUBMIT-V3-ISSUES-qi-7/ISSUE-qubes-issues-11382 && python3 /srv/lanes/council.py --item RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11382 --round 2 --kind prose --repo QubesOS/qubes-issues --author claude-opus-5-5 body.md title.txt > council-r2.out 2>&1; echo "CDONE 11382 rc=$?") &
(cd /srv/lanes/RESUBMIT-V3-ISSUES-qi-7/ISSUE-qubes-issues-11383 && python3 /srv/lanes/council.py --item RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11383 --round 2 --kind prose --repo QubesOS/qubes-issues --author claude-opus-5-5 body.md > council-r2.out 2>&1; echo "CDONE 11383 rc=$?") &
wait
echo ALLDONE
