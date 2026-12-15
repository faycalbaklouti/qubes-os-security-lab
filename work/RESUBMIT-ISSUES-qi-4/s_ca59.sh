
cd /srv/qubes-lab/repos/qubes-core-admin 2>/dev/null || { echo NO-CLONE; exit 0; }
git fetch -q origin 2>/dev/null
git log -1 --format='%h %cd %s' 59dd525 2>&1
git tag --contains 59dd525 2>/dev/null | head -5
git branch -r --contains 59dd525 2>/dev/null | head -5
git show 59dd525 --stat 2>/dev/null | head -20
git show 59dd525 -- qubes/devices.py 2>/dev/null | head -80
