#!/bin/bash
# Changes a system: run only in dom0 of a scratch Qubes OS installation.
# The steps of the bug report, typed as a user would, with their output.
# Usage: ticket-steps.sh            the report's steps (rwx first, then ro)
#        ticket-steps.sh ro-first   the control: ro in pillar before the first setup
#        ticket-steps.sh cleanup    remove sys-gui and restore policy and pillar
set -u
PILLAR=/srv/pillar/base/qvm/sys-gui.sls
INC=/etc/qubes/policy.d/include
run() { printf '$ %s\n' "$*"; eval "$*"; }

setup() {
  run "sudo qubesctl top.enable qvm.sys-gui > /dev/null"
  run "sudo qubesctl top.enable qvm.sys-gui pillar=True > /dev/null"
  run "sudo qubesctl --dom0-only state.highstate > /dev/null 2>&1; echo \"exit code: \$?\""
  run "sudo qubesctl top.disable qvm.sys-gui > /dev/null"
}

create_from_gui() {
  qvm-prefs sys-gui qrexec_timeout 300; qvm-prefs sys-gui memory 600; qvm-prefs sys-gui maxmem 0
  run "qvm-start sys-gui"
  run "echo -n 'name=test label=red' | qvm-run -p sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' | tr '\\0' ' '; rc=\${PIPESTATUS[1]}; echo; echo \"exit code: \$rc\""
  run "qvm-ls --no-spinner --fields NAME,CLASS,LABEL test"
}

case "${1-steps}" in
cleanup)
  qvm-check -q test 2> /dev/null && qvm-remove -f test
  qvm-kill sys-gui 2> /dev/null; qvm-remove -f sys-gui
  rm -f /etc/qubes/policy.d/50-gui-sys-gui.policy /usr/share/xsessions/sys-gui.desktop
  sed -i '/^sys-gui /d' $INC/admin-global-rwx $INC/admin-global-ro $INC/admin-local-rwx
  sed -i "s/admin-global-permissions: 'ro'/admin-global-permissions: 'rwx'/" $PILLAR
  qubesctl top.disable qvm.sys-gui > /dev/null 2>&1; qubesctl top.disable qvm.sys-gui pillar=True > /dev/null 2>&1
  echo "cleaned up"
  ;;
ro-first)
  run "cat /etc/qubes-release; rpm -q qubes-mgmt-salt-dom0-virtual-machines"
  echo
  echo "# Control: ro in pillar before the first setup"
  run "sudo sed -i \"s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/\" $PILLAR; grep admin-global-permissions $PILLAR"
  setup
  run "grep -c '^sys-gui ' $INC/admin-global-rwx $INC/admin-global-ro"
  create_from_gui
  ;;
steps)
  run "cat /etc/qubes-release; rpm -q qubes-mgmt-salt-dom0-virtual-machines"
  echo
  echo "# 1. Set up sys-gui with the shipped pillar"
  run "grep admin-global-permissions $PILLAR"
  setup
  echo
  echo "# 2. Lower the permission to ro and apply the state again"
  run "sudo sed -i \"s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/\" $PILLAR"
  run "sudo qubesctl top.enable qvm.sys-gui > /dev/null"
  run "sudo qubesctl --dom0-only state.highstate 2> /dev/null | tail -n 8; echo \"exit code: \${PIPESTATUS[0]}\""
  run "grep '^sys-gui ' $INC/admin-global-rwx"
  echo
  echo "# 3. Create a qube from sys-gui"
  create_from_gui
  ;;
esac
