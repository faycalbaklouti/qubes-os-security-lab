#!/bin/bash
cd /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work
L=/srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/logs
G="-c user.name=check -c user.email=check@invalid"
mk() { rm -rf t/$2; git -C $1 worktree prune; git -C $1 worktree add -q --detach /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/t/$2 $3; }
# arm: held 8753 tests only (production files from new main)
mk qubes-desktop-linux-manager dlm-8753t origin/main
git -C t/dlm-8753t $G am -q --3way /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/held/8753.patch && git -C t/dlm-8753t checkout -q origin/main -- qubes_config/global_config/basics_handler.py qubes_config/global_config/updates_handler.py
echo "dlm-8753t prod files restored: $(git -C t/dlm-8753t diff --name-only origin/main | tr '\n' ' ')" > $L/dlm-8753t.log
# arm: held EXP-U12 test only
mk qubes-app-linux-pdf-converter pdf-u12t origin/main
git -C t/pdf-u12t $G am -q --3way /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work/held/pdf-output-symlink.patch && git -C t/pdf-u12t checkout -q origin/main -- qubespdfconverter/client.py
echo "pdf-u12t prod file restored: $(git -C t/pdf-u12t diff --name-only origin/main | tr '\n' ' ')" > $L/pdf-u12t.log
chmod -R a+rwX t/pdf-u12t
# 366 notify revision merged into new main
mk qubes-desktop-linux-manager dlm-366n origin/main
git -C t/dlm-366n $G merge -q --no-edit --no-ff refs/held366n/rv3/366n && echo "dlm-366n tree $(git -C t/dlm-366n rev-parse --short=12 HEAD^{tree})" > $L/dlm-366n.log
QM="nice -n 10 podman run --rm --network=none -v /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work:/w:Z localhost/rv3qm-ci-f41 bash /w/qm.sh"
DL="nice -n 10 podman run --rm --network=none -v /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work:/w:Z localhost/rv3dlm-f41 bash /w/dlm.sh"
$DL dlm-8753t qubes_config/tests/test_update_handler.py qubes_config/tests/test_basics_handler.py >> $L/dlm-8753t.log 2>&1
nice -n 10 podman run --rm --network=none --user 1000:1000 -v /srv/lanes/UPSTREAM-DELTA-GAP-20261216/work:/w:Z localhost/rv3qm-ci-f41 bash /w/pdf.sh pdf-u12t >> $L/pdf-u12t.log 2>&1
$DL dlm-366n qui/tests/test_device_widget.py qui/tests/test_device_input_warning.py >> $L/dlm-366n.log 2>&1
$DL dlm-main qubes_config/tests qui > $L/dlm-main-full.log 2>&1
$QM qm-main qubesmanager/tests > $L/qm-main-full.log 2>&1
echo RUN2-DONE
