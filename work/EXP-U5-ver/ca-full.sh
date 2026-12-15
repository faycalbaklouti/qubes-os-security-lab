#!/bin/bash
L=/srv/qubes-lab/runs/completion-20261212/EXP-U5-ver; J=/srv/qubes-lab/runs/completion-20261212/J-ci; R=$L/src/qubes-core-admin
rm -rf $L/ut; git clone -q -b u5v-main $R $L/ut
podman run --rm -v "$L/ut":/src:ro -v /srv/qubes-lab/repos/qubes-core-qrexec:/qrexec:ro -v "$J/stub":/stub:ro,Z localhost/perf2-pr1006-pylint:f43 bash -c '
dnf install -q -y python3-pyasyncore python3-setuptools python3-lxml python3-docutils >/dev/null 2>&1
pip3 install --quiet --root-user-action=ignore -r /src/ci/requirements.txt pytest >/dev/null 2>&1
useradd -m t; cp -a /src /tmp/s; mkdir /tmp/q; cp -a /qrexec/qrexec /tmp/q/; cd /tmp/s; git config --global --add safe.directory /tmp/s; python3 setup.py -q egg_info >/dev/null 2>&1; chown -R t /tmp/s /tmp/q
for rev in HEAD HEAD~1; do git checkout -q $rev -- qubes/api/admin.py qubes/tests/api_admin.py; chown -R t /tmp/s
runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q:/tmp/s python3 -m pytest -p no:cacheprovider qubes/tests/api_admin.py -W ignore -q 2>&1 | grep -E "^FAILED" | sed "s/ - .*//" | sort > /tmp/f.$rev.txt; echo "$rev: $(wc -l < /tmp/f.$rev.txt) failed"; done
echo "diff of failing test names (HEAD~1 vs HEAD):"; diff /tmp/f.HEAD~1.txt /tmp/f.HEAD.txt && echo "identical"
'
rm -rf $L/ut
