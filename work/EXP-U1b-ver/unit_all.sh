#!/bin/sh
# Unit/lint runs for both patches in a Fedora 41 container (verbatim logs).
L=/srv/qubes-lab/runs/completion-20261212/EXP-U1b-ver
cd "$L"
rm -rf ci-cac ci-cal
cp -a cac ci-cac
cp -a cal ci-cal
podman run --rm -v "$L/ci-cac:/src:Z" -w /src localhost/l1-f41-coredom0 sh -c '
dnf -q -y install python3-tqdm python3-pyxdg python3-pip python3-lxml python3-docutils python3-xlib git >/dev/null 2>&1
pip3 install -q pylint==4.0.4 mock >/dev/null 2>&1
git config --global --add safe.directory /src
pip3 install -q -e . --no-deps >/dev/null 2>&1
echo "### qubes-core-admin-client $(git log --oneline -1 HEAD)"
echo "\$ git checkout 9bd168a -- qubesadmin/tools/qvm_template.py   # main code, new test"
git checkout -q 9bd168a -- qubesadmin/tools/qvm_template.py
echo "\$ PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_012_extract_rpm_symlink"
PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_012_extract_rpm_symlink 2>&1 | tail -12
git checkout -q HEAD -- qubesadmin/tools/qvm_template.py
echo
echo "\$ git checkout HEAD -- qubesadmin/tools/qvm_template.py   # with the fix"
echo "\$ PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template qubesadmin.tests.tools.qvm_template_postprocess"
PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template qubesadmin.tests.tools.qvm_template_postprocess 2>&1 | grep -E "^(FAIL|ERROR):|^Ran|^OK|^FAILED"
echo
echo "### same suites on main 9bd168a (baseline)"
git stash -q; git checkout -q 9bd168a
PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.tools.qvm_template qubesadmin.tests.tools.qvm_template_postprocess 2>&1 | grep -E "^(FAIL|ERROR):|^Ran|^OK|^FAILED"
git checkout -q -
echo
echo "\$ PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin/tools/qvm_template.py qubesadmin/tests/tools/qvm_template.py"
PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin/tools/qvm_template.py qubesadmin/tests/tools/qvm_template.py 2>&1 | tail -3
' > logs/f01-unit.log 2>&1
podman run --rm -v "$L/ci-cal:/src:Z" -w /src localhost/l1-f41-coredom0 sh -c '
dnf -q -y install python3-pytest python3-qubesadmin python3-pip python3-mypy git >/dev/null 2>&1
pip3 install -q black pylint >/dev/null 2>&1
git config --global --add safe.directory /src
echo "### qubes-core-admin-linux $(git log --oneline -1 HEAD)"
echo "\$ git checkout f2120f6 -- vmupdate/qube_connection.py   # main code, new test"
git checkout -q f2120f6 -- vmupdate/qube_connection.py
echo "\$ python3 -m pytest -q -p no:warnings vmupdate/tests/test_qube_connection.py"
python3 -m pytest -q -p no:warnings vmupdate/tests/test_qube_connection.py 2>&1 | grep -E "^E |^FAILED|passed|failed"
git checkout -q HEAD -- vmupdate/qube_connection.py
echo
echo "\$ python3 -m pytest -q -p no:warnings vmupdate/tests   # with the fix"
python3 -m pytest -q -p no:warnings vmupdate/tests 2>&1 | grep -E "passed|failed"
echo
echo "\$ black --check -l 80 vmupdate/qube_connection.py vmupdate/tests/test_qube_connection.py"
black --check -l 80 vmupdate/qube_connection.py vmupdate/tests/test_qube_connection.py 2>&1
echo "\$ pylint --rcfile=.pylintrc vmupdate/qube_connection.py"
pylint --rcfile=.pylintrc vmupdate/qube_connection.py 2>&1 | tail -2
echo "\$ mypy --ignore-missing-imports vmupdate/qube_connection.py"
mypy --ignore-missing-imports vmupdate/qube_connection.py 2>&1 | tail -1
' > logs/f02-unit.log 2>&1
rm -rf ci-cac ci-cal
cat logs/f01-unit.log logs/f02-unit.log
