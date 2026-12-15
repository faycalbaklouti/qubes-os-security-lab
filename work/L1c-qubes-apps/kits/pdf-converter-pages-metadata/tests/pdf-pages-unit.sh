#!/bin/bash
cd /src && python3 -B -m unittest discover -p 'test_*.py' -s qubespdfconverter -t . 2>&1 | grep -E "^(FAIL|ERROR):|^Ran|^OK|^FAILED|ValueError"
