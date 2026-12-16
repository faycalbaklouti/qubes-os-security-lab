#!/bin/sh
(cd /srv/lanes/RESUBMIT-V3-ISSUES-qi-9/ISSUE-qubes-issues-11355 && python3 /srv/lanes/council.py --item RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11355 --round 1 --kind plan --repo QubesOS/qubes-issues --author claude-opus-5-5 PLAN.md > council-r1.out 2>&1; echo "CDONE 11355 rc=$?") &
(cd /srv/lanes/RESUBMIT-V3-ISSUES-qi-9/ISSUE-qubes-issues-11356 && python3 /srv/lanes/council.py --item RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11356 --round 1 --kind plan --repo QubesOS/qubes-issues --author claude-opus-5-5 PLAN.md > council-r1.out 2>&1; echo "CDONE 11356 rc=$?") &
(cd /srv/lanes/RESUBMIT-V3-ISSUES-qi-9/ISSUE-qubes-issues-11362 && python3 /srv/lanes/council.py --item RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11362 --round 1 --kind plan --repo QubesOS/qubes-issues --author claude-opus-5-5 PLAN.md > council-r1.out 2>&1; echo "CDONE 11362 rc=$?") &
(cd /srv/lanes/RESUBMIT-V3-ISSUES-qi-9/ISSUE-qubes-issues-11365 && python3 /srv/lanes/council.py --item RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11365 --round 1 --kind plan --repo QubesOS/qubes-issues --author claude-opus-5-5 PLAN.md > council-r1.out 2>&1; echo "CDONE 11365 rc=$?") &
(cd /srv/lanes/RESUBMIT-V3-ISSUES-qi-9/ISSUE-qubes-issues-11374 && python3 /srv/lanes/council.py --item RESUBMIT-V3-ISSUES-qi-9-qubes-issues-11374 --round 1 --kind plan --repo QubesOS/qubes-issues --author claude-opus-5-5 PLAN.md > council-r1.out 2>&1; echo "CDONE 11374 rc=$?") &
wait
echo ALLDONE
