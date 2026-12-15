#!/bin/bash
cd /srv/e2e/if3/work
./ci.sh A-tests-only-on-main origin/main A-tests.patch qubesmanager/tests/test_qube_manager.py::test_321_clear_threads_nested qubesmanager/tests/test_vm_settings.py::test_114_clear_threads_nested qubesmanager/tests/test_qube_manager.py::test_320_clear_threads
./ci.sh B-tests-only-on-main origin/main B-tests.patch qubesmanager/tests/test_clone_vm.py::test_08_edit_name_with_dot qubesmanager/tests/test_qube_manager.py::test_237_searchbox_dot
./ci.sh A-full-suite fix/10996-clear-threads none
./ci.sh B-full-suite fix/10433-name-dot none
echo UNIT_RUNS_DONE > logs/unit-runs.done
