#!/bin/bash
set -u
J=/srv/qubes-lab/runs/completion-20261212/JQ-ADV20-REMOTEVM
cd $J/work
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
[ -d venv ] || python3 -m venv venv >/dev/null
. venv/bin/activate
pip -q install pytest >/dev/null 2>&1; python -m pytest --version
cd qrexec
C=96ed05148b42072ef10149eb2f5e29e8a523aab0
git checkout -q -f $C
echo "== arm A: fix commit"; python -m pytest -q qrexec/tests/policy/parser.py -k "test_13" -p no:cacheprovider 2>&1 | tail -4
echo "== arm B: main parser.py with the new tests (fix reverted)"; git checkout -q $C^ -- qrexec/policy/parser.py
python -m pytest -q qrexec/tests/policy/parser.py -k "test_13" -p no:cacheprovider 2>&1 | grep -E "FAILED|passed|failed" | tail -6
git checkout -q $C -- qrexec/policy/parser.py
echo "== arm C: fix again"; python -m pytest -q qrexec/tests/policy/parser.py -k "test_13" -p no:cacheprovider 2>&1 | tail -2
echo "== full policy test dir on fix"; python -m pytest -q qrexec/tests/policy -p no:cacheprovider 2>&1 | tail -3
git checkout -q -f $C^
echo "== full policy test dir on main"; python -m pytest -q qrexec/tests/policy -p no:cacheprovider 2>&1 | tail -3
git status --short | head; git checkout -q -f $C
