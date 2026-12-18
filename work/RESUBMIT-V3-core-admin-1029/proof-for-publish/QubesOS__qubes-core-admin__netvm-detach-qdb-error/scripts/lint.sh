#!/bin/bash
# The repository's CI lint (black -l80, pylint, mypy) on one tree, in the CI container (build host, nice 19).
# usage: lint.sh <tree> <label> <out-dir>
set -u
TREE=$1; LABEL=$2; OUT=$3
mkdir -p "$OUT"
nice -n 19 podman run --rm --cpus 3 -v "$TREE":/src:ro,Z -v "$OUT":/out:Z localhost/qubes-ci-ca bash -c '
cp -a /src /t && cd /t
echo "== '"$LABEL"': $(git -C /src rev-parse HEAD 2>/dev/null || echo tree) $(python3 -m black --version | head -1); $(python3 -m pylint --version | head -1); $(python3 -m mypy --version)"
echo "-- black"; python3 -m black -l80 --check --diff --extend-exclude artifacts/ qubes 2>&1 | tail -5; echo "black rc=${PIPESTATUS[0]}"
echo "-- pylint"; PYTHONPATH=test-packages:/opt/qubes-core-qrexec timeout 1800 python3 -m pylint qubes 2>&1 | grep -E "^qubes/|rated" | sort; echo "pylint done"
echo "-- mypy"; timeout 1200 python3 -m mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes 2>&1 | tail -3
' > "$OUT/lint-$LABEL.txt" 2>&1
echo "LINT-DONE $LABEL"
