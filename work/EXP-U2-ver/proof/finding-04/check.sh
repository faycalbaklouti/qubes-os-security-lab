#!/bin/bash
# EXP-U2-04 check: is the broken XPath on main reachable?
cd /srv/qubes-lab/runs/completion-20261212/EXP-U2-ver/build/qubes-core-admin
echo "qubes-core-admin origin/main = $(git rev-parse origin/main)  ($(git log -1 --format=%ci origin/main))"
echo "--- the two expressions on main (qubes/storage/__init__.py):"
git grep -n 'vid=volume.vid' origin/main -- qubes/storage/__init__.py
git grep -n "/dev/\$vid" origin/main -- qubes/storage/__init__.py
echo "--- introduced by:"; git log --format='%h %ad %an: %s' --date=short -S'/dev/$vid' origin/main -- qubes/storage/__init__.py
echo "--- is it in release4.3 / v4.3.54?"; git grep -c "/dev/\$vid" v4.3.54 -- qubes/storage/__init__.py || echo "no (v4.3.54 has the old loop)"
echo "--- callers of Storage.attach(), Storage.detach(), _is_already_attached() anywhere on main (whole tree, tests included):"
git grep -n -E "storage\.(attach|detach)\(|_is_already_attached\(" origin/main -- . | grep -v "def _is_already_attached" 
echo "--- same search over all 204 audited repos:"
( cd /srv/qubes-lab/repos && timeout 120 grep -rIn --exclude-dir=.git -E "\.storage\.(attach|detach)\(" . | head -5 ); echo "(end of list)"
echo "--- lxml behaviour of the two expressions:"
python3 - <<'PY'
import lxml.etree as E
x = E.fromstring('<domain><devices><disk type="block"><source dev="/dev/qubes_dom0/vm-a-private"/><target dev="xvdi"/></disk></devices></domain>')
vid = "qubes_dom0/vm-a-private"
print("main :", x.xpath("//domain/devices/disk/source[@dev='/dev/$vid']", vid=vid))
print("fixed:", [e.tag for e in x.xpath("//domain/devices/disk[source/@dev=concat('/dev/', $vid)]", vid=vid)])
PY
