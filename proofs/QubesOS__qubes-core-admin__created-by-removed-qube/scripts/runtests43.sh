#!/bin/bash
# release4.3: run-tests uses qubes.tests.run; use pytest directly after egg_info
cd /src/${TREE:-qubes-core-admin}
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
export PYTHONPATH=test-packages:/src/qubes-core-qrexec QUBES_TEST=1
python3 -m pytest -q -p no:cacheprovider "$@"
