#!/bin/bash
wt=$1; shift
cd /w/t/$wt || exit 2
echo "== $wt $(python3 -V 2>&1)"
PYTHONPATH=/w/qubes-core-admin-client:/w/qubes-core-qrexec xvfb-run -a python3 -m pytest -q -p no:cacheprovider "$@" 2>&1 | tail -n 15
echo "exit=${PIPESTATUS[0]}"
