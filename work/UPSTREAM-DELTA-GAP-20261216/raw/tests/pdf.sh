#!/bin/bash
wt=$1
cd /w/t/$wt || exit 2
echo "== $wt $(python3 -V 2>&1) uid=$(id -u)"
HOME=/tmp PYTHONPATH=/w/pydeps python3 -m unittest discover -p 'test_*.py' -s qubespdfconverter -t . 2>&1 | tail -n 12
echo "exit=${PIPESTATUS[0]}"
