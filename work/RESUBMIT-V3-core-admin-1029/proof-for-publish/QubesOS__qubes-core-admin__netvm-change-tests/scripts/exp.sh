#!/bin/bash
podman run --rm -v "$1":/src:ro,Z -v /srv/lanes/RESUBMIT-V3-core-admin-1029/work/scratch_detach_fail.py:/scratch.py:ro,Z localhost/qubes-ci-ca bash -c '
cp -a /src /t && cd /t && cp /scratch.py qubes/tests/scratch_detach_fail.py && export QUBES_TEST=1 PYTHONPATH=test-packages:/opt/qubes-core-qrexec
python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1
timeout 600 python3 -m pytest -q -s -p no:cacheprovider qubes/tests/scratch_detach_fail.py::TC_99_DetachFails::test_999_detach_fails 2>&1 | grep -E "RESULT|passed|failed"
timeout 600 python3 -m pytest -q -p no:cacheprovider "qubes/tests/app.py::TC_90_Qubes::test_208_default_netvm_change" "qubes/tests/app.py::TC_90_Qubes::test_209_default_netvm_reset" "qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same" "qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused" qubes/tests/vm/mix/net.py 2>&1 | grep -E "^(FAILED|ERROR)|passed|failed|no tests ran" | sed -E "s/ - .*//"
'
