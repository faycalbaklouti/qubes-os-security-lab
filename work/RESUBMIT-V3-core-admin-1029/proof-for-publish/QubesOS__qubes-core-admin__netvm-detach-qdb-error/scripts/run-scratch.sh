#!/bin/bash
# usage: run-scratch.sh <out-dir> <tree-dir>...   (CI container on the build host, nice 19, 3 CPUs)
set -u
OUT=$1; shift
SCRATCH=/srv/lanes/RESUBMIT-V3-core-admin-1029/qdb-loop/scratch_loop_errors.py
mkdir -p "$OUT"
for tree in "$@"; do
  name=$(basename "$tree")
  rev="HEAD $(git -C "$tree" rev-parse --short HEAD) tree $(git -C "$tree" rev-parse HEAD^{tree}) $(git -C "$tree" status --porcelain | wc -l) uncommitted"
  nice -n 19 podman run --rm --cpus 3 -v "$tree":/src:ro,Z -v "$SCRATCH":/scratch.py:ro,Z localhost/qubes-ci-ca bash -c '
cp -a /src /t && cd /t && export QUBES_TEST=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
echo "== tree '"$name"': '"$rev"', app.py sha256 $(sha256sum qubes/app.py | cut -c1-16), net.py sha256 $(sha256sum qubes/vm/mix/net.py | cut -c1-16)"
cat /scratch.py >> qubes/tests/app.py
timeout 600 python3 -m pytest -p no:cacheprovider -s -q "qubes/tests/app.py::TC_99_LoopErrors" 2>&1 | grep -o -E "SCRATCH.*|[0-9]+ (passed|failed).*" | tail -20
' > "$OUT/$name.log" 2>&1
  echo "SCRATCH-DONE $name"
done
echo "SCRATCH-ALL-DONE"
