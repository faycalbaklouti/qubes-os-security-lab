#!/bin/bash
# Inside a throwaway container. /src/main = QubesOS/qubes-core-qrexec main, /src/pr = PR #262 head.
set -u
cp -a /src/main /w-main; cp -a /src/pr /w-pr
cp /w-pr/qrexec/tests/policy/admin.py /w-main/qrexec/tests/policy/admin.py
mkdir -p /var/log/qubes
echo "== $(cat /etc/fedora-release); $(python3 --version); pytest $(python3 -c 'import pytest;print(pytest.__version__)')"
echo "== main $(git -C /w-main rev-parse HEAD) (+ PR's qrexec/tests/policy/admin.py)"
echo "== PR   $(git -C /w-pr rev-parse HEAD)"
echo; echo "### A. main, /run/qubes/policy.d ABSENT (old setup)"
ls -ld /run/qubes/policy.d 2>&1
(cd /w-main && python3 -m pytest -q -p no:cacheprovider qrexec/tests/policy/admin.py::test_register_argument_validation_and_mode 2>&1 | grep -E "^E |passed|failed|Error" | head -8)
mkdir -p /run/qubes/policy.d
echo; echo "### B. main, /run/qubes/policy.d PRESENT"
ls -ld /run/qubes/policy.d
(cd /w-main && python3 -m pytest -p no:cacheprovider -q qrexec/tests/policy/admin.py::test_register_argument_validation_and_mode 2>&1 | tail -40)
echo; echo "### C. PR head, /run/qubes/policy.d PRESENT"
(cd /w-pr && python3 -m pytest -p no:cacheprovider -q qrexec/tests/policy/admin.py 2>&1 | tail -3)
echo; echo "### D. real script, main: direct calls"
REPO=/w-main python3 /probe.py
echo; echo "### E. real script, PR head: direct calls"
REPO=/w-pr python3 /probe.py
