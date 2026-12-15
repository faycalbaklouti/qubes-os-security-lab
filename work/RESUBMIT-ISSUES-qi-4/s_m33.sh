#!/bin/bash
L=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-ISSUES-qi-4/ISSUE-qubes-issues-11379/context
grep -n -E 'a6c13960|PR head|head' $L/r2-permalink-65-README.md | head -5
cd /srv/qubes-lab/repos/qubes-app-linux-usb-proxy
{ echo "# git -C qubes-app-linux-usb-proxy log -1 --format=fuller 4591e95c"; git log -1 --format=fuller 4591e95c053a7092b42cee2216739e1d217ac4e5; echo; echo "# merges on the path from fbe494a2 to origin/main"; git log --ancestry-path --merges --format='%H %cd %s' --date=iso fbe494a2..origin/main; echo; echo "# fbe494a2 is an ancestor of 4591e95c^2 (the merged branch)?"; git merge-base --is-ancestor fbe494a2 4591e95c^2 && echo yes; echo "# fbe494a2 is an ancestor of 4591e95c^1 (main before the merge)?"; git merge-base --is-ancestor fbe494a2 4591e95c^1 && echo yes || echo no; } > $L/r4-usbproxy-merge-4591e95c.txt 2>&1
cat $L/r4-usbproxy-merge-4591e95c.txt
