#!/bin/sh
R=/srv/qubes-lab/repos
O=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-mgmt-salt/sibling
mkdir -p $O
g() { git -C $R/$1 show "$2:$3" > "$O/$4" 2>/dev/null && echo "ok $4 $(wc -l < $O/$4)" || echo "MISSING $1 $2 $3"; }
g qubes-core-admin-client origin/main qubesadmin/app.py client-main-app.py
g qubes-core-admin-client origin/main qubesadmin/vm/__init__.py client-main-vm.py
g qubes-core-admin-client origin/main qubesadmin/exc.py client-main-exc.py
g qubes-core-admin-client origin/main qubesadmin/backup/dispvm.py client-main-backup-dispvm.py
g qubes-core-admin-client origin/release4.3 qubesadmin/exc.py client-r43-exc.py
g qubes-core-admin-client origin/release4.3 qubesadmin/app.py client-r43-app.py
g qubes-core-admin-client origin/main doc/manpages/qvm-backup-restore.rst client-main-qvm-backup-restore.rst
g qubes-core-admin origin/main qubes/vm/dispvm.py core-main-dispvm.py
g qubes-core-admin origin/release4.3 qubes/vm/dispvm.py core-r43-dispvm.py
g qubes-core-admin origin/main qubes/vm/__init__.py core-main-vm-init.py
g qubes-core-admin origin/main qubes/api/admin.py core-main-api-admin.py
g qubes-core-admin origin/release4.3 qubes/api/admin.py core-r43-api-admin.py
g qubes-core-admin origin/main qubes/app.py core-main-app.py
g qubes-core-admin origin/release4.3 qubes/app.py core-r43-app.py
g qubes-core-admin origin/main qubes/exc.py core-main-exc.py
g qubes-core-admin origin/release4.3 qubes/exc.py core-r43-exc.py
g qubes-ansible origin/main plugins/strategy/qubes_proxy.py ansible-main-qubes_proxy.py
echo "== tags"
git -C $R/qubes-core-admin tag --contains 3b2dcc1b 2>/dev/null | head -5
git -C $R/qubes-core-admin describe --tags origin/release4.3 2>/dev/null
git -C $R/qubes-core-admin describe --tags origin/main 2>/dev/null
git -C $R/qubes-core-admin log -1 --format='%H %cI %s' 3b2dcc1b 2>&1 | head -2
git -C $R/qubes-core-admin log -1 --format='%H %cI %s' 4a97c1bf 2>&1 | head -2
git -C $R/qubes-core-admin log -1 --format='%H %cI %s' 01e36751 2>&1 | head -2
git -C $R/qubes-core-admin log -3 --format='%h %cI %s' origin/release4.3
git -C $R/qubes-core-admin-client describe --tags origin/main origin/release4.3 2>/dev/null
find $R/qubes-ansible -name 'qubes_proxy.py' | head
git -C $R/qubes-ansible grep -n -i 'disp-mgmt' origin/main | head -20
