#!/bin/bash
. "$(dirname "$0")/lib.sh"
echo "=== SETUP: test qubes, and a backup that holds a qube named $RESTORED ==="
hdr
pkgs
run_cmd "qvm-create --class AppVM --template fedora-44-xfce --label black $MGMT && qvm-prefs $MGMT template_for_dispvms True && qvm-prefs $MGMT netvm '' && qvm-features $MGMT internal 1 && qvm-prefs $MGMT maxmem 1500"
run_cmd "qvm-prefs $MGMT | grep -E '^(template|template_for_dispvms|netvm|memory|maxmem|label) '"
for q in $TARGET $PLAIN $OTHER $SP1 $SP2; do
  run_cmd "qvm-create --class AppVM --template fedora-44-xfce --label red $q && qvm-prefs $q netvm '' && qvm-prefs $q vcpus 1 && qvm-prefs $q maxmem 1500 && qvm-prefs $q management_dispvm $MGMT"
done
for q in $STORE $RESTORED; do
  run_cmd "qvm-create --class AppVM --template fedora-44-xfce --label red $q && qvm-prefs $q netvm '' && qvm-prefs $q vcpus 1 && qvm-prefs $q maxmem 1500"
done
run_cmd "qvm-clone fedora-44-xfce $TPL_FEDORA && qvm-prefs $TPL_FEDORA management_dispvm $MGMT && qvm-prefs $TPL_FEDORA maxmem 1500"
run_cmd "qvm-clone debian-13-xfce $TPL_DEBIAN && qvm-prefs $TPL_DEBIAN management_dispvm $MGMT && qvm-prefs $TPL_DEBIAN maxmem 1500"
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM | grep -E '^(disp-mgmt-)?$PFX' | sort"
echo "--- the backup's author puts its own qubes.SaltLinuxVM into the qube's /usr/local, which is kept in its private volume"
run_cmd "cat $L/qubes.SaltLinuxVM"
run_cmd "qvm-start $RESTORED"
run_cmd "qvm-run -p -u root $RESTORED 'mkdir -p /rw/usrlocal/etc/qubes-rpc && cat > /rw/usrlocal/etc/qubes-rpc/qubes.SaltLinuxVM && chmod 755 /rw/usrlocal/etc/qubes-rpc/qubes.SaltLinuxVM && ls -l /usr/local/etc/qubes-rpc/' < $L/qubes.SaltLinuxVM"
run_cmd "qvm-shutdown --wait $RESTORED"
echo "--- back it up and remove it"
printf 'throwaway-passphrase\n' > $L/bkpass && chmod 600 $L/bkpass
run_cmd "qvm-start $STORE"
run_cmd "qvm-backup --yes --passphrase-file $L/bkpass --dest-vm $STORE /home/user $RESTORED"
run_cmd "qvm-remove --force $RESTORED"
BK=$(qvm-run -p $STORE 'ls -1 /home/user | grep ^qubes-backup- | tail -1')
run_cmd "qvm-run -p $STORE 'mv /home/user/$BK /home/user/untrusted-backup.qubes && ls -l /home/user/untrusted-backup.qubes'"
run_cmd "qvm-shutdown --wait $STORE"
run_cmd "qvm-ls --raw-list | grep -c '^disp-mgmt-$PFX'"
echo SCRIPT_DONE setup
