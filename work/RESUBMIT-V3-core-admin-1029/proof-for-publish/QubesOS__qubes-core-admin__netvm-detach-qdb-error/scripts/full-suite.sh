#!/bin/bash
# usage: full-suite.sh <out-dir> <tree-dir>...   (whole qubes/tests in the CI container on the build host, nice 19, 3 CPUs)
set -u
OUT=$1; shift
mkdir -p "$OUT"
for tree in "$@"; do
  name=$(basename "$tree")
  nice -n 19 podman run --rm --cpus 3 -v "$tree":/src:ro,Z localhost/qubes-ci-ca bash -c '
cp -a /src /t && cd /t && export QUBES_TEST=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
timeout 3000 python3 -m pytest -q -p no:cacheprovider -rfE qubes/tests 2>&1 | grep -E "^(FAILED|ERROR) |[0-9]+ (passed|failed)" | sed -E "s/ - .*//"
' > "$OUT/$name.log" 2>&1
  grep -E "^(FAILED|ERROR) " "$OUT/$name.log" | sort > "$OUT/$name.failures"
  echo "SUITE-DONE $name $(tail -1 "$OUT/$name.log")"
done
echo "SUITE-ALL-DONE"
