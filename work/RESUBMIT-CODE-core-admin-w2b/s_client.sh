#!/bin/sh
cd /srv/qubes-lab/repos/qubes-core-admin-client || exit 1
git fetch -q origin 2>/dev/null
echo "client main: $(git log -1 --format='%H %cI %s' origin/main)"
echo '--- klass property (origin/main)'
git show origin/main:qubesadmin/vm/__init__.py | grep -n "def klass" -A 32
echo '--- run_service dom0 check'
git show origin/main:qubesadmin/vm/__init__.py | grep -n "dom0" | head -20
echo '--- app.py get_blind / clockvm'
git show origin/main:qubesadmin/app.py | grep -n "get_blind\|def clockvm\|blind" | head -20
echo '--- git log for klass assert'
git log --format='%h %an %ad %s' --date=short -S'vm_list_data.count' origin/main -- qubesadmin/vm/__init__.py | cat
echo '--- submissions rows'
grep -n -E 'qubes-core-admin-linux(/pull/|#)253\b|qubes-core-qubesdb(/pull/|#)89\b|qubes-issues(/issues/|#)1137[1-4]\b' /srv/qubes-lab/tracker/docs/submissions.md | cut -c1-420
