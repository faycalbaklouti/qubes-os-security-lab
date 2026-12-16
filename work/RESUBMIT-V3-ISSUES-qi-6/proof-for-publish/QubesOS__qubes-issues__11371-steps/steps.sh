set -u
run() { echo "\$ $*"; sh -c "$*"; rc=$?; [ $rc -ne 0 ] && echo "[exit status $rc]"; return 0; }
echo "# $(date -u +%FT%TZ) QubesOS/qubes-issues#11371: steps run as written, as the dom0 user"
echo "# $(cat /etc/qubes-release); $(rpm -q qubes-core-dom0 qubes-core-admin-client | tr '\n' ' ')"
echo "# defaults before the steps: default_guivm=$(qubes-prefs default_guivm) default_audiovm=$(qubes-prefs default_audiovm)"
echo "# 1. Create a qube to act as a non-default GUI and audio qube, and a disposable template that uses it"
run qvm-create --class AppVM --label red --prop netvm= gui-test
run qvm-create --class AppVM --label red --prop netvm= --prop template_for_dispvms=True test-dvm
run qvm-prefs test-dvm guivm gui-test
run qvm-prefs test-dvm audiovm gui-test
echo "# 2. Create a named disposable from that template"
run qvm-create --class DispVM --label red --template test-dvm test-disp
echo "# 3. List its GUI and audio qubes and its tags"
run qvm-prefs test-disp guivm
run qvm-prefs test-disp audiovm
run qvm-tags test-disp
echo "# Afterwards: remove the three qubes"
run qvm-remove -f test-disp test-dvm gui-test
echo "# after the steps: $(qvm-ls --raw-list | grep -c -E '^(gui-test|test-dvm|test-disp)$') test qubes left"
echo "# $(date -u +%FT%TZ) end"
