#!/bin/bash
tree=$1; tag=$2
out=/work/ci-logs/$tag; mkdir -p $out
git config --global --add safe.directory '*'
cd /work/$tree || exit 97
{ echo "tree=$tree head=$(git rev-parse HEAD) dirty=$(git status --short | wc -l)"; cat /etc/fedora-release; python3 --version; python3 -m black --version; python3 -m pylint --version; python3 -m mypy --version; python3 -m pytest --version; } > $out/versions.txt 2>&1
python3 -m black -l80 --diff --check --extend-exclude artifacts/ qubes > $out/black.txt 2>&1; echo "black_rc=$?" >> $out/rc.txt
( mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > $out/mypy.txt 2>&1; echo "mypy_rc=$?" >> $out/rc.txt ) &
( PYTHONPATH=test-packages:/work/qubes-core-qrexec python3 -m pylint qubes > $out/pylint.txt 2>&1; echo "pylint_rc=$?" >> $out/rc.txt ) &
QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests > $out/tests.txt 2>&1; echo "tests_rc=$?" >> $out/rc.txt
wait
echo "CI_DONE $tag $(tr '\n' ' ' < $out/rc.txt)"
