#!/bin/bash
cd /srv/qubes-lab/repos/qubes-app-linux-usb-proxy || exit 1
git fetch -q origin 2>/dev/null
echo "== log main (last 6)"; git log --format='%h %an %ad %s' --date=iso -6 origin/main
echo "== show 9d4e53d stat"; git show --stat --format='%H%n%an %ad%n%s%n%b' 9d4e53d | head -30
echo "== on_device_list_attached on main"; git show origin/main:qubesusbproxy/core3ext.py | grep -n -A14 'def on_device_list_attached' | head -40
echo "== fbe494a2 present on main?"; git merge-base --is-ancestor fbe494a2 origin/main && echo "fbe494a2 is an ancestor of main"
echo "== tags containing 9d4e53d"; git tag --contains 9d4e53d | head
echo "== branches"; git branch -r --contains fbe494a2 | head
