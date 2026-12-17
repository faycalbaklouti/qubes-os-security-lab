#!/bin/bash
podman run --rm -v "$1":/src:ro,Z -v /srv/lanes/RESUBMIT-V3-core-admin-1029/work/scratch_detach_fail.py:/scratch.py:ro,Z localhost/qubes-ci-ca bash -c '
cp -a /src /t && cd /t && cp /scratch.py qubes/tests/scratch_detach_fail.py && export QUBES_TEST=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
timeout 600 python3 -m pytest -q -s -p no:cacheprovider "qubes/tests/scratch_detach_fail.py::TC_99_DetachFails::test_996_retry_reset" "qubes/tests/scratch_detach_fail.py::TC_99_DetachFails::test_997_retry_same_netvm" "qubes/tests/scratch_detach_fail.py::TC_99_DetachFails::test_998_retry_none" "qubes/tests/scratch_detach_fail.py::TC_99_DefaultDetachFails::test_999_default_retry" 2>&1 | grep -E "RESULT|passed|failed"
'
