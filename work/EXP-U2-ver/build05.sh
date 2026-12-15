#!/bin/bash
set -e
L=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver
cd $L/build/qubes-core-admin-client
git checkout -q -f u2v-main; git reset -q --hard origin/main
sed -i "s/        return bool(self.config\['ephemeral_volatile'\])/        return self.config['ephemeral_volatile'] == 'True'/" qubesadmin/storage.py
python3 $L/mkpatch05.py
git commit -qam "storage: parse Pool.ephemeral_volatile as a boolean"; git diff origin/main > $L/patches/qubes-core-admin-client-main.patch
cat $L/patches/qubes-core-admin-client-main.patch
echo "--- after (patched main):"; PYTHONPATH=. python3 -m unittest qubesadmin.tests.storage 2>&1 | tail -4
git stash -q 2>/dev/null || true; git checkout -q origin/main -- qubesadmin/storage.py
echo "--- before (new test on unpatched main storage.py):"; PYTHONPATH=. python3 -m unittest qubesadmin.tests.storage 2>&1 | grep -E "^(FAIL|AssertionError|Ran|FAILED|OK)"
git checkout -q -f u2v-main
