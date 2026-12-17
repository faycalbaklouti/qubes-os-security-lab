#!/bin/bash
# Unit-test arms for the #1044 revision in the repository's CI container (lab host, nice 19, 3 CPUs).
# usage: ut-arms.sh <out-dir> <arm>...   (arms are worktrees under work/arms1044/)
set -u
OUT=$1; shift
ARMS=/srv/lanes/RESUBMIT-V3-core-admin-1029/work/arms1044
mkdir -p "$OUT"
SEL="qubes/tests/app.py::TC_90_Qubes::test_208_default_netvm_change qubes/tests/app.py::TC_90_Qubes::test_209_default_netvm_reset qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused qubes/tests/app.py::TC_90_Qubes::test_212_default_netvm_change_network_error qubes/tests/vm/mix/net.py"
for arm in "$@"; do
  nice -n 19 podman run --rm --cpus 3 -v "$ARMS/$arm":/src:ro,Z -v "$OUT":/out:Z localhost/qubes-ci-ca bash -c '
cp -a /src /t && cd /t && export QUBES_TEST=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
echo "== arm '"$arm"': app.py sha256 $(sha256sum qubes/app.py | cut -c1-16), net.py sha256 $(sha256sum qubes/vm/mix/net.py | cut -c1-16), tests/app.py sha256 $(sha256sum qubes/tests/app.py | cut -c1-16)"
timeout 900 python3 -m pytest -v -p no:cacheprovider -rfE '"$SEL"' 2>&1 | grep -E "test_21[0-2]|test_20[89]|SUB|passed|failed|error|Error" | grep -v "^qubes/tests/vm/mix/net.py::.*PASSED" | tail -40
' > "$OUT/$arm.log" 2>&1
  echo "ARM-DONE $arm $(tail -1 "$OUT/$arm.log")"
done
echo "UT-ARMS-DONE"
