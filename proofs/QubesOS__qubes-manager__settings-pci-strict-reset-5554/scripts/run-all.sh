#!/bin/bash
# host side (lab host): sources, the two PR test packages, and the three-arm unit tests in the Fedora 41 container
W=/srv/lanes/EXP-U14-VER-R2/work/ctr-run
cd $W
R="nice -n 10 podman run --rm -v $W:/w:Z localhost/exp-u14-r2:41"
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
bash $W/prep-src.sh
$R cat /root/deps.txt
rm -rf $W/rpms
echo "=== RPM builds (tag + PR commit, package spec)"
$R bash /w/rpm-build.sh qubes-manager pr-tag 1.0.u14r2pr 2>&1 | grep -v "^$" | tail -6
$R bash /w/rpm-build.sh qubes-desktop-linux-manager pr-tag 1.0.u14r2pr 2>&1 | grep -v "^$" | tail -6
ls -la $W/rpms; sha256sum $W/rpms/*.rpm

QT_ARGS=(qubesmanager/tests/test_vm_settings.py -k "test_605 or test_606" -rf)
DT_ARGS=(qubes_config/tests/test_update_handler.py::test_updates_checker_save_first_exception qubes_config/tests/test_update_handler.py::test_complete_handle_dom0updatevm qubes_config/tests/test_basics_handler.py::test_memory_handler -rf)
for repo in qubes-manager qubes-desktop-linux-manager; do
  if [ $repo = qubes-manager ]; then A=("${QT_ARGS[@]}"); FULL=(qubesmanager/tests/test_vm_settings.py); else A=("${DT_ARGS[@]}"); FULL=(qubes_config/tests qui/tests); fi
  for ref in testonly pr pr-reverted; do
    echo "=== $repo: the PR's new tests on $ref"
    $R bash /w/unit.sh $repo $ref "${A[@]}"
  done
  for ref in main pr; do
    echo "=== $repo: full suite ${FULL[*]} on $ref"
    $R bash /w/unit.sh $repo $ref "${FULL[@]}"
  done
done
echo ALL_DONE
