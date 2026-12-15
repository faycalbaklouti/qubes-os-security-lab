#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U7-ver
mkdir -p "$L/logs" "$L/work"
rm -rf "$L/work/ca"
git clone -q /srv/qubes-lab/repos/qubes-core-admin "$L/work/ca"
cd "$L/work/ca"
git fetch -q origin
git checkout -q d6f47cb426bfe65aff8cc444d37cde7e147d5c3d
git bundle unbundle "$L/kits/f01/features-request-limit.bundle"
git checkout -q -B fix/features-request-limit 84dc557e1c4a3e7ceb7ba451f08e3c1ab5da38dd

echo "=== git log -1 ==="
git log -1 --stat

echo "=== merge-tree check against open PRs ==="
for pr in 997 999 1000 1004 1005 1006 1007 1010 1011 1012 1013 1014 1015 1016 1017 1018 1019 1020; do
  git fetch -q https://github.com/QubesOS/qubes-core-admin.git "pull/$pr/head:refs/remotes/pr/$pr" || continue
  if git merge-tree --write-tree HEAD "refs/remotes/pr/$pr" >/dev/null 2>&1; then
    echo "PR #$pr: CLEAN"
  else
    echo "PR #$pr: CONFLICT"
  fi
done

echo "=== CI container: pytest (after), pylint, black, mypy ==="
J=/srv/qubes-lab/runs/completion-20261212/J-ci
podman run --rm -v "$L/work/ca":/src:ro -v /srv/qubes-lab/repos/qubes-core-qrexec:/qrexec:ro -v "$J/stub":/stub:ro,Z localhost/perf2-pr1006-pylint:f43 bash -c '
set -e
dnf install -q -y python3-pyasyncore python3-setuptools python3-lxml python3-docutils >/dev/null 2>&1
pip3 install --quiet --root-user-action=ignore -r /src/ci/requirements.txt pytest black mypy >/dev/null 2>&1
useradd -m t; cp -a /src /tmp/s; mkdir /tmp/q; cp -a /qrexec/qrexec /tmp/q/; chown -R t /tmp/s /tmp/q
cd /tmp/s
python3 --version
pylint --version | head -1
echo "--- black --check -l 80 ---"
black --check -l 80 qubes/api/misc.py qubes/tests/api_misc.py
echo "--- pylint ---"
PYTHONPATH=/stub:test-packages:/tmp/q pylint qubes/api/misc.py qubes/tests/api_misc.py
echo "--- mypy ---"
PYTHONPATH=/stub:test-packages:/tmp/q mypy --ignore-missing-imports qubes/api/misc.py
echo "--- pytest AFTER (84dc557e) ---"
runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q python3 -m pytest -v -p no:cacheprovider qubes/tests/api_misc.py -W ignore
echo "--- pytest BEFORE (unpatched misc.py, literal 1024/1025 behavioral check) ---"
git config --global --add safe.directory /tmp/s
git checkout HEAD~1 -- qubes/api/misc.py
sed -i "s/qubes.api.misc.MAX_FEATURES_REQUEST/1024/g" qubes/tests/api_misc.py
chown -R t /tmp/s
runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q python3 -m pytest -v -p no:cacheprovider qubes/tests/api_misc.py -W ignore || true
' | tee "$L/logs/unit-ci.log"

rm -rf "$L/work/ca"
echo "CI_DONE"
