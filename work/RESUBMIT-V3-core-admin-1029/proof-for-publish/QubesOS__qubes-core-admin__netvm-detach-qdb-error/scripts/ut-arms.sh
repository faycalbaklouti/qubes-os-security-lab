#!/bin/bash
# usage: ut-arms.sh <out-dir> <arm-dir>...   (CI container on the build host, nice 19, 3 CPUs)
set -u
OUT=$1; shift
mkdir -p "$OUT"
for tree in "$@"; do
  name=$(basename "$tree")
  rev="HEAD $(git -C "$tree" rev-parse --short HEAD), uncommitted: $(git -C "$tree" status --porcelain | tr '\n' ' ')"
  nice -n 19 podman run --rm --cpus 3 -v "$tree":/src:ro,Z localhost/qubes-ci-ca bash -c '
cp -a /src /t && cd /t && export QUBES_TEST=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
echo "== arm '"$name"': '"$rev"'; app.py sha256 $(sha256sum qubes/app.py | cut -c1-16), net.py sha256 $(sha256sum qubes/vm/mix/net.py | cut -c1-16), tests/app.py sha256 $(sha256sum qubes/tests/app.py | cut -c1-16), catch: $(grep -c "qubesdb.Error," qubes/app.py)"
echo "-- selected: qubes/tests/app.py -k default_netvm, qubes/tests/vm/mix/net.py"
timeout 900 python3 -m pytest -v -p no:cacheprovider -rfE qubes/tests/app.py -k default_netvm 2>&1 | grep -E "::test_|SUBFAIL|SUBPASS|Error:|^E  |passed|failed" | tail -60
timeout 900 python3 -m pytest -v -p no:cacheprovider -rfE qubes/tests/vm/mix/net.py::TC_00_NetVMMixin::test_145_netvm_change 2>&1 | grep -E "SUBFAIL|SUBPASS|Error:|passed|failed" | tail -12
timeout 900 python3 -m pytest -q -p no:cacheprovider qubes/tests/vm/mix/net.py 2>&1 | tail -2
' > "$OUT/$name.log" 2>&1
  echo "ARM-DONE $name"
done
echo "UT-ARMS-DONE"
