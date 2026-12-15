#!/bin/bash
cd /srv/e2e/if3/work
rm -f logs/unit-runs2.done
./ci.sh B-tests-only-on-main origin/main B-tests.patch qubesmanager/tests/test_clone_vm.py::test_08_edit_name_with_dot qubesmanager/tests/test_qube_manager.py::test_237_searchbox_dot
./ci.sh B-full-suite fix/10433-name-dot none
{ echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"; podman run --rm --network=none -v /srv/e2e/if3/work:/w:Z localhost/if3-qmgr-test:41 bash /w/lint.sh; } > logs/lint.log 2>&1
echo DONE > logs/unit-runs2.done
