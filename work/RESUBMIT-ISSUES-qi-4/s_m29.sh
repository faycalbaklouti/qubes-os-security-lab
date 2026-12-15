#!/bin/bash
cd /srv/qubes-lab/repos/qubes-app-linux-usb-proxy
git fetch -q origin 2>/dev/null
echo "main   $(git rev-parse origin/main)"; echo "master $(git rev-parse origin/master)"
git log -1 --format='master head: %h %ad %s' --date=iso origin/master
git merge-base --is-ancestor 9d4e53d7 origin/master && echo "revert is on master" || echo "revert NOT on master"
git merge-base --is-ancestor fbe494a2 origin/master && echo "fbe494a2 is on master" || echo "fbe494a2 not on master"
git ls-remote --symref origin HEAD 2>/dev/null | head -2
git branch -r | head
