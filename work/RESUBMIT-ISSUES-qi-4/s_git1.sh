#!/bin/bash
cd /srv/qubes-lab/repos || exit 1
ls -d qubes-core-admin qubes-core-admin-linux qubes-core-qubesdb qubes-core-agent-linux qubes-core-qrexec qubes-app-linux-usb-proxy qubes-video-companion qubes-app-u2f qubes-core-admin-client 2>&1
for r in qubes-core-admin qubes-core-agent-linux qubes-core-qrexec qubes-app-linux-usb-proxy qubes-video-companion; do
  echo "=== $r"; cd /srv/qubes-lab/repos/$r
  git fetch -q origin 2>/dev/null
  echo "origin/main: $(git rev-parse origin/main 2>/dev/null) $(git log -1 --format=%cI origin/main 2>/dev/null)"
  git branch -r | tr -s ' \n' ' '; echo
  git tag --sort=-creatordate | head -6 | tr '\n' ' '; echo
done
cd /srv/qubes-lab/repos/qubes-core-admin
echo "--- c62902d2 / c2201b7a containment (core-admin)"
git branch -r --contains c62902d2 2>&1 | tr -s ' \n' ' '; echo
git tag --contains c62902d2 2>&1 | head -5 | tr '\n' ' '; echo
git log -1 --format='%H %cI %s' c62902d2; git log -1 --format='%H %cI %s' c2201b7a
git grep -n "_get_template_feature_options" origin/release4.3 -- qubes/api/admin.py | head -3; echo "(release4.3 grep done)"
git grep -n "_get_template_feature_options" origin/main -- qubes/api/admin.py | head -5
cd /srv/qubes-lab/repos/qubes-app-linux-usb-proxy
echo "--- fbe494a2 containment (usb-proxy)"
git log -1 --format='%H %cI %s' fbe494a2
git branch -r --contains fbe494a2 2>&1 | tr -s ' \n' ' '; echo
git tag --contains fbe494a2 2>&1 | head -5 | tr '\n' ' '; echo "(tags done)"
git log --oneline -5 origin/main
cd /srv/qubes-lab/repos/qubes-video-companion
echo "--- 4dcf565 (qvc)"
git log -1 --format='%H %cI %s' 4dcf565
git branch -r --contains 4dcf565 2>&1 | tr -s ' \n' ' '; echo
git tag --contains 4dcf565 2>&1 | head -8 | tr '\n' ' '; echo "(tags done)"
git log --oneline -3 origin/main; git log --oneline -3 origin/release4.3 2>/dev/null
