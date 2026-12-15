#!/bin/bash
# core-admin: pytest before/after (events tests), black, pylint; merge-tree vs our open PRs
L=/srv/qubes-lab/runs/completion-20261212/EXP-U5-ver
J=/srv/qubes-lab/runs/completion-20261212/J-ci
R=$L/src/qubes-core-admin
for br in u5v-main u5v-r43; do
 rm -rf $L/ut; git clone -q -b $br $R $L/ut
 echo "##### $br $(git -C $R rev-parse --short $br) (base $(git -C $R rev-parse --short $br~1))"
 podman run --rm -v "$L/ut":/src:ro -v /srv/qubes-lab/repos/qubes-core-qrexec:/qrexec:ro -v "$J/stub":/stub:ro,Z localhost/perf2-pr1006-pylint:f43 bash -c '
dnf install -q -y python3-pyasyncore python3-setuptools python3-lxml python3-docutils >/dev/null 2>&1
pip3 install --quiet --root-user-action=ignore -r /src/ci/requirements.txt pytest black >/dev/null 2>&1
useradd -m t; cp -a /src /tmp/s; mkdir /tmp/q; cp -a /qrexec/qrexec /tmp/q/; chown -R t /tmp/s /tmp/q
cd /tmp/s; git config --global --add safe.directory /tmp/s; python3 setup.py -q egg_info >/dev/null 2>&1; chown -R t /tmp/s; ls -d *.egg-info
echo "--- black --check -l 80 ---"; black --check -l 80 qubes/api/admin.py qubes/tests/api_admin.py 2>&1
echo "--- pylint (changed files) ---"; PYTHONPATH=/stub:test-packages:/tmp/q pylint qubes/api/admin.py qubes/tests/api_admin.py 2>&1 | tail -8; echo "--- pylint on base (HEAD~1) for comparison ---"; git stash -q 2>/dev/null; git checkout -q HEAD~1 -- qubes/api/admin.py qubes/tests/api_admin.py; PYTHONPATH=/stub:test-packages:/tmp/q pylint qubes/api/admin.py qubes/tests/api_admin.py 2>&1 | tail -4; git checkout -q HEAD -- qubes/api/admin.py qubes/tests/api_admin.py
echo "--- pytest AFTER ---"
runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q:/tmp/s python3 -m pytest -p no:cacheprovider qubes/tests/api_admin.py -k "events" -W ignore -q 2>&1 | tail -4
echo "--- pytest full api_admin AFTER ---"
runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q:/tmp/s python3 -m pytest -p no:cacheprovider qubes/tests/api_admin.py -W ignore -q 2>&1 | tail -3
echo "--- pytest BEFORE (fix reverted in qubes/api/admin.py) ---"
git checkout HEAD~1 -- qubes/api/admin.py; chown -R t /tmp/s
runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q:/tmp/s python3 -m pytest -p no:cacheprovider qubes/tests/api_admin.py -k "events" -W ignore -q 2>&1 | grep -E "^FAILED|^E  |passed|failed" | head -12
'
 rm -rf $L/ut
done
echo "##### merge-tree u5v-main vs our open core-admin PRs"
cd $R
for pr in 997 999 1000 1005 1006 1007 1010 1011 1014 1015 1016 1017 1018 1019; do
  git fetch -q origin "pull/$pr/head:refs/remotes/pr/$pr" || continue
  a=$(git merge-tree --write-tree u5v-main "refs/remotes/pr/$pr" >/dev/null 2>&1 && echo CLEAN || echo CONFLICT); b=$(git merge-tree --write-tree origin/main "refs/remotes/pr/$pr" >/dev/null 2>&1 && echo CLEAN || echo CONFLICT); echo "PR #$pr: with fix $a, with plain origin/main $b"
done
echo "##### merge-tree client u5v-main vs our open client PRs"
cd $L/src/qubes-core-admin-client
for pr in 540 541 542 543 544 545; do
  git fetch -q origin "pull/$pr/head:refs/remotes/pr/$pr" || continue
  git merge-tree --write-tree u5v-main "refs/remotes/pr/$pr" >/dev/null 2>&1 && echo "PR #$pr: CLEAN" || echo "PR #$pr: CONFLICT"
done
