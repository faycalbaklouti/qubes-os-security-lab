#!/bin/sh
L=/srv/qubes-lab/runs/completion-20261212/JQ12-U1b
cd "$L" && rm -rf ci && git clone -q /srv/qubes-lab/runs/completion-20261212/EXP-U1b-ver/cac -b qvm-template-regular-files ci
podman run --rm -v "$L/ci:/src:Z" -w /src localhost/l1-f41-coredom0 sh -c '
dnf -q -y install python3-tqdm python3-pyxdg python3-pip python3-lxml python3-docutils python3-xlib git >/dev/null 2>&1
pip3 install -q pylint==4.0.4 mock >/dev/null 2>&1
git config --global --add safe.directory /src
pip3 install -q -e . --no-deps >/dev/null 2>&1
echo "HEAD $(git log --oneline -1)"
PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template qubesadmin.tests.tools.qvm_template_postprocess 2>&1 | grep -E "^(FAIL|ERROR):|^Ran|^OK|^FAILED"
echo "--- mutant: check removed"
git checkout -q 9bd168a -- qubesadmin/tools/qvm_template.py
PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_012_extract_rpm_symlink 2>&1 | grep -E "Error|^Ran|^OK|^FAILED"
git checkout -q HEAD -- qubesadmin/tools/qvm_template.py
echo "--- fifo variant (not committed)"
sed -i "s|os.symlink(victim, tpl_dir + ./root.img.part.00.)|os.mkfifo(tpl_dir + \"/root.img.part.00\")|" qubesadmin/tests/tools/qvm_template.py
grep -n mkfifo qubesadmin/tests/tools/qvm_template.py
PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_012_extract_rpm_symlink 2>&1 | grep -E "Error|^Ran|^OK|^FAILED"
git checkout -q HEAD -- qubesadmin/tests/tools/qvm_template.py
'
rm -rf "$L/ci"
