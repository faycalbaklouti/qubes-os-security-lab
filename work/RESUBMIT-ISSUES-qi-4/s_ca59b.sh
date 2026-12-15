
cd /srv/qubes-lab/repos/qubes-core-admin || exit 0
git remote -v | head -2
git log -1 --format='%h %an <%ae> | %cn | %cd' 59dd525
git log --oneline origin/release4.3 -S 'port.backend_domain == attached.backend_domain' -- qubes/devices.py | head -5
git describe --tags --abbrev=0 origin/release4.3 2>/dev/null
git log -1 --format='%h %cd %s' origin/release4.3
git tag -l 'v4.3.5*' | tail -5
for t in v4.3.53 v4.3.55 v4.3.56; do printf '%s: ' $t; git show $t:qubes/devices.py 2>/dev/null | grep -c 'port.backend_domain == attached.backend_domain'; done
git show origin/release4.3:qubes/devices.py | grep -n -A3 'def detach' | head -20
