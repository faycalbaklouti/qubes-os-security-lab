#!/bin/bash
wt=$1; shift
cd /w/t/$wt || exit 2
make ui res >/dev/null 2>&1 || echo "make ui res failed"
echo "== $wt $(python3 -V 2>&1) qubesadmin from /w/qubes-core-admin-client"
PYTHONPATH=/w/qubes-core-admin-client:/w/t/$wt xvfb-run -a python3 -m pytest -q -p no:cacheprovider "$@" 2>&1 | tail -n 15
echo "exit=${PIPESTATUS[0]}"
