#!/bin/bash
# unit tests: new tests against unpatched code (must fail) and patched code (must pass), plus the existing suites
L=/srv/qubes-lab/runs/completion-20261212/EXP-U2-ver
mkdir -p $L/proof/unit
CA=$L/build/qubes-core-admin; UP=$L/build/qubes-app-linux-usb-proxy; CL=$L/build/qubes-core-admin-client
t() { # name dir pythonpath args...
  local n=$1 d=$2 pp=$3; shift 3
  ( cd $d; echo "\$ git log -1: $(git log -1 --format='%h %s')"; echo "\$ git status --short: $(git status --short | tr '\n' ' ')"; echo "\$ python3 -m pytest $*"; PYTHONPATH=$pp nice -n 19 timeout 900 python3 -m pytest -q -p no:cacheprovider "$@" 2>&1 | tail -25 ) > $L/proof/unit/$n.log 2>&1
  echo "== $n: $(tail -1 $L/proof/unit/$n.log)"
}
# --- finding 03, core-admin main
cd $CA; git checkout -q -f u2v-main
t f03-core-admin-main-after $CA $CA qubes/tests/devices_block.py qubes/tests/devices.py
git checkout -q origin/main -- qubes/ext/block.py templates/libvirt/devices/block.xml
t f03-core-admin-main-before-newtests-on-unpatched-code $CA $CA qubes/tests/devices_block.py -k "test_084 or test_085"
git checkout -q -f u2v-main
# --- finding 01, usb-proxy main
cd $UP; git checkout -q -f u2v-main
t f01-usb-proxy-main-after $UP $UP:$CA qubesusbproxy/tests.py -k TC_30
git checkout -q origin/main -- qubesusbproxy/core3ext.py
t f01-usb-proxy-main-before-newtest-on-unpatched-code $UP $UP:$CA qubesusbproxy/tests.py -k test_090
git checkout -q -f u2v-main
# --- finding 05, client main
cd $CL; git checkout -q -f u2v-main
t f05-client-main-after $CL $CL qubesadmin/tests/storage.py qubesadmin/tests/tools/qvm_pool.py
