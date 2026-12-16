#!/bin/bash
cd /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work
L=/srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/logs; mkdir -p $L
QM="nice -n 10 podman run --rm --network=none -v /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work:/w:Z localhost/rv3qm-ci-f41 bash /w/qm.sh"
DL="nice -n 10 podman run --rm --network=none -v /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work:/w:Z localhost/rv3dlm-f41 bash /w/dlm.sh"
echo "host $(hostname) boot $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) images qm=$(podman image inspect --format '{{.Id}}' localhost/rv3qm-ci-f41 | cut -c1-12) dlm=$(podman image inspect --format '{{.Id}}' localhost/rv3dlm-f41 | cut -c1-12)" > $L/env.txt
$QM qm-main qubesmanager/tests/test_backup.py qubesmanager/tests/test_backup_utils.py qubesmanager/tests/test_clone_vm.py qubesmanager/tests/test_utils.py > $L/qm-main.log 2>&1
$QM qm-main qubesmanager/tests/test_qube_manager.py qubesmanager/tests/test_vm_settings.py -k "clear_threads or searchbox" > $L/qm-main-k.log 2>&1
$QM qm-484 qubesmanager/tests/test_clipboard.py > $L/qm-484.log 2>&1
$QM qm-488 qubesmanager/tests/test_backup.py qubesmanager/tests/test_restore.py qubesmanager/tests/test_utils.py > $L/qm-488.log 2>&1
$DL dlm-main qubes_config/tests/test_update_handler.py > $L/dlm-main.log 2>&1
$DL dlm-8753 qubes_config/tests/test_update_handler.py qubes_config/tests/test_basics_handler.py > $L/dlm-8753.log 2>&1
$DL dlm-363 qui/updater/tests/test_progress_page.py > $L/dlm-363.log 2>&1
$DL dlm-368 qui/updater/tests/test_progress_page.py > $L/dlm-368.log 2>&1
$DL dlm-365 qubes_config/tests/test_gtk_utils.py > $L/dlm-365.log 2>&1
$DL dlm-366 qui/tests/test_device_input_warning.py > $L/dlm-366.log 2>&1
$DL dlm-10896 qubes_config/tests/test_device_attachments.py > $L/dlm-10896.log 2>&1
mkdir -p /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/pydeps && podman run --rm -v /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work:/w:Z localhost/rv3qm-ci-f41 bash -c "python3 -m pip install -q --target /w/pydeps click tqdm python-magic 2>&1 | tail -3; chmod -R a+rX /w/pydeps" > $L/pydeps.log 2>&1
chmod -R a+rwX /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/t/pdf-main /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/t/pdf-u12
nice -n 10 podman run --rm --network=none --user 1000:1000 -v /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work:/w:Z localhost/rv3qm-ci-f41 bash /w/pdf.sh pdf-main > $L/pdf-main.log 2>&1
nice -n 10 podman run --rm --network=none --user 1000:1000 -v /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work:/w:Z localhost/rv3qm-ci-f41 bash /w/pdf.sh pdf-u12 > $L/pdf-u12.log 2>&1
echo RUNALL-DONE
