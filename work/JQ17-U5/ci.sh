#!/bin/bash
D=/srv/qubes-lab/runs/completion-20261212/JQ17-U5
J=/srv/qubes-lab/runs/completion-20261212/J-ci
R=/srv/qubes-lab/runs/completion-20261212/EXP-U5-ver/src/qubes-core-admin
git -C $R fetch -q origin main
rm -rf $D/ut; git clone -q $R $D/ut; cd $D/ut; git checkout -q -b jq origin/main 2>/dev/null || git checkout -q -b jq $(git -C $R rev-parse origin/main)
echo "base $(git rev-parse --short HEAD)"; git apply $D/jq.diff && git -c user.name=t -c user.email=t@t commit -qam jq && echo applied
podman run --rm -v "$D/ut":/src:ro -v /srv/qubes-lab/repos/qubes-core-qrexec:/qrexec:ro -v "$J/stub":/stub:ro,Z localhost/perf2-pr1006-pylint:f43 bash -c '
dnf install -q -y python3-pyasyncore python3-setuptools python3-lxml python3-docutils >/dev/null 2>&1
pip3 install --quiet --root-user-action=ignore -r /src/ci/requirements.txt pytest black >/dev/null 2>&1
useradd -m t; cp -a /src /tmp/s; mkdir /tmp/q; cp -a /qrexec/qrexec /tmp/q/; chown -R t /tmp/s /tmp/q
cd /tmp/s; git config --global --add safe.directory /tmp/s; python3 setup.py -q egg_info >/dev/null 2>&1; chown -R t /tmp/s
echo "--- black ---"; black --check -l 80 qubes/api/admin.py qubes/tests/api_admin.py 2>&1
echo "--- pylint ---"; PYTHONPATH=/stub:test-packages:/tmp/q pylint qubes/api/admin.py qubes/tests/api_admin.py 2>&1 | tail -4
echo "--- events AFTER ---"; runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q:/tmp/s python3 -m pytest -p no:cacheprovider qubes/tests/api_admin.py -k "events or 278" -W ignore -q 2>&1 | tail -2
echo "--- full AFTER ---"; runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q:/tmp/s python3 -m pytest -p no:cacheprovider qubes/tests/api_admin.py -W ignore -q 2>&1 | grep FAILED | sort > /tmp/fa; tail -1 /tmp/fa; wc -l < /tmp/fa
git checkout -q HEAD~1 -- qubes/api/admin.py; chown -R t /tmp/s
echo "--- events BEFORE (fix reverted) ---"; runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q:/tmp/s python3 -m pytest -p no:cacheprovider qubes/tests/api_admin.py -k "events or 278" -W ignore -q 2>&1 | grep -E "^FAILED|passed|failed"
git checkout -q HEAD~1 -- qubes/tests/api_admin.py; chown -R t /tmp/s
echo "--- full BEFORE (plain main) ---"; runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q:/tmp/s python3 -m pytest -p no:cacheprovider qubes/tests/api_admin.py -W ignore -q 2>&1 | grep FAILED | sort > /tmp/fb; wc -l < /tmp/fb
echo "--- failing-set diff before/after ---"; diff /tmp/fb /tmp/fa && echo IDENTICAL
'
echo "--- merge-tree vs open PRs ---"
cd $R
for pr in 1013 1019 1020 1021 1012 1004 1003 989 939 970; do
  git fetch -q origin "pull/$pr/head:refs/remotes/pr/$pr" || continue
  git -C $D/ut fetch -q $R refs/remotes/pr/$pr:refs/pr/$pr
  a=$(git -C $D/ut merge-tree --write-tree jq refs/pr/$pr >/dev/null 2>&1 && echo CLEAN || echo CONFLICT); b=$(git -C $D/ut merge-tree --write-tree jq~1 refs/pr/$pr >/dev/null 2>&1 && echo CLEAN || echo CONFLICT); echo "PR #$pr: with fix $a, plain main $b"
done
