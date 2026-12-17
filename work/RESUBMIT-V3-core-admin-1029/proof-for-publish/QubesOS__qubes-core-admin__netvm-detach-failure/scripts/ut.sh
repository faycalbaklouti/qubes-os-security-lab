#!/bin/bash
# $1 = tree, $2 = label
set -u
OUT=/srv/lanes/RESUBMIT-V3-core-admin-1029/work/ut-out
mkdir -p $OUT
podman run --rm -v "$1":/src:ro,Z -v $OUT:/out:Z localhost/qubes-ci-ca bash -c '
cp -a /src /t && cd /t && export QUBES_TEST=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
timeout 2400 python3 -m pytest -q -p no:cacheprovider -rfE qubes/tests --ignore=qubes/tests/integ > /out/'"$2"'.log 2>&1
echo "rc=$?" >> /out/'"$2"'.log
grep -E "^(FAILED|ERROR) " /out/'"$2"'.log | sed -E "s/ - .*//" | sort > /out/'"$2"'.fails
' 
echo "UT-DONE-$2"
