#!/bin/bash
# test-8867 lab script, runs as root in the private lab's dom0.
# usage: lab.sh <env|fixture MODE|show|info ARM|backup ARM CASE|restore ARM CASE|nodom0 ARM|integ ARM|mutant|cleanup>
D=/root/test-8867
U=user; H=/home/user
IMM=$H/.config/xfce4/desktop/icons.screen0-1024x768.rc
BK=/var/tmp/r8867-bk; PASS=/var/tmp/r8867-pass.txt
ts() { date -u +%FT%T.%3NZ; }
run() { echo "### $(ts) \$ $*"; "$@"; local rc=$?; echo "### exit=$rc"; return $rc; }
asuser() { echo "### $(ts) [as $U] \$ $*"; runuser -u $U -- env HOME=$H "$@"; local rc=$?; echo "### exit=$rc"; return $rc; }
hdr() { T0=$(date +%s); echo "===== $1 | $(ts) | host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) | $(rpm -q qubes-core-dom0) | backup.py sha256 $(sha256sum /usr/lib/python3*/site-packages/qubes/backup.py | cut -c1-16)"; }
show() {
  echo "--- files in $H (owner:group mode type name):"
  stat -c '%U:%G %a %F %N' $H/r8867-ordinary.txt $H/r8867-link $H/r8867-root-owned.txt $H/r8867-root-dir $H/r8867-root-dir/inner.txt $IMM 2>&1
  [ -e $IMM ] && lsattr $IMM
  true
}
unfixture() {
  [ -e $IMM ] && chattr -i $IMM
  rm -rf $H/r8867-ordinary.txt $H/r8867-link $H/r8867-root-owned.txt $H/r8867-root-dir $IMM
  echo "scenario fixture removed (the integration tests make their own files)"
}
fixture() {   # with-immutable | no-immutable
  [ -e $IMM ] && chattr -i $IMM
  rm -rf $H/r8867-ordinary.txt $H/r8867-link $H/r8867-root-owned.txt $H/r8867-root-dir $IMM
  runuser -u $U -- sh -c "echo ordinary > $H/r8867-ordinary.txt && ln -s r8867-ordinary.txt $H/r8867-link"
  # root-owned leftovers, as after 'sudo bash'
  echo root-owned > $H/r8867-root-owned.txt; chmod 600 $H/r8867-root-owned.txt
  mkdir $H/r8867-root-dir; echo inner > $H/r8867-root-dir/inner.txt
  if [ "$1" = with-immutable ]; then
    # the reporter's case: a user file made immutable with 'sudo chattr +i'
    runuser -u $U -- sh -c "mkdir -p $(dirname $IMM) && echo icons > $IMM"
    chattr +i $IMM
  fi
  echo "fixture $1 created"; show
}
case "$1" in
env)
  hdr env
  run uname -r; run cat /etc/qubes-release
  run sh -c "xl info | grep -E '^xen_(version|extra)'"
  run rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin qubes-manager qubes-core-qrexec-dom0 xen coreutils tar
  run sh -c 'rpm -V qubes-core-dom0; echo rpm-V-exit=$?'
  run sh -c 'systemctl show qubesd -p User -p MainPID; ps -o user,pid,cmd -p $(systemctl show qubesd -p MainPID --value)'
  run id $U; run getent group qubes
  run df -h $H /var/tmp
  run du -sh $H
  run sh -c 'ls -ld /etc/qubes/backup; ls -la /etc/qubes/backup'
  run sh -c 'cat /sys/kernel/mm/ksm/run 2>/dev/null || echo no-ksm-sysfs'
  ;;
fixture) fixture "$2" ;;
show) show ;;
info)   # what Qubes Manager's backup wizard does on its confirm page (qubesmanager/backup.py current_page_changed)
  hdr "info $2"
  install -d -o $U -m 755 $BK; echo qubes8867 > $PASS; chown $U $PASS
  echo "--- before:"; show
  install -o root -m 644 $D/info_as_manager.py /var/tmp/r8867-info_as_manager.py
  asuser python3 /var/tmp/r8867-info_as_manager.py
  echo "--- after:"; show
  echo "--- qubesd journal since the call:"
  journalctl -u qubesd --since "@$T0" --no-pager -o cat | grep -E -A3 'Traceback|chown|CalledProcessError|Error' | tail -25
  ;;
backup)  # ARM CASE
  hdr "backup $2 $3"
  install -d -o $U -m 755 $BK; echo qubes8867 > $PASS; chown $U $PASS
  rm -f $BK/qubes-*
  echo "--- before:"; show
  asuser timeout 900 qvm-backup --yes --passphrase-file $PASS $BK dom0
  echo "--- after:"; show
  ls -la $BK
  echo "--- qubesd journal since the call:"
  journalctl -u qubesd --since "@$T0" --no-pager -o cat | grep -E -A3 'Traceback|chown|CalledProcessError' | tail -25
  ;;
restore)  # ARM CASE: restore dom0 home from the newest backup as the user
  hdr "restore $2 $3"
  f=$(ls -t $BK/qubes-* 2>/dev/null | grep -v in-progress | head -1)
  [ -n "$f" ] || { echo "no backup file to restore"; exit 1; }
  before=$(ls -d $H/home-restore-* 2>/dev/null)
  echo y | asuser timeout 900 qvm-backup-restore --passphrase-file $PASS "$f"
  new=$(comm -13 <(echo "$before" | sort) <(ls -d $H/home-restore-* 2>/dev/null | sort))
  echo "new restore dir: $new"
  R=$new/dom0-home/$U
  echo "--- restored copies (owner:group mode type name):"
  stat -c '%U:%G %a %F %N' $R/r8867-ordinary.txt $R/r8867-link $R/r8867-root-owned.txt $R/r8867-root-dir $R/r8867-root-dir/inner.txt $R/.config/xfce4/desktop/icons.screen0-1024x768.rc 2>&1
  echo "--- content check (original vs restored):"
  for p in r8867-ordinary.txt r8867-root-owned.txt r8867-root-dir/inner.txt; do cmp $H/$p $R/$p && echo "same: $p"; done
  [ -e $R/.config/xfce4/desktop/icons.screen0-1024x768.rc ] && lsattr $R/.config/xfce4/desktop/icons.screen0-1024x768.rc
  echo "--- files in the restored tree not owned by $U:"; find $new ! -user $U | head; echo "(end)"
  rm -rf "$new"; rm -f "$f"
  ;;
nodom0)  # regression: backup and restore of a qube without dom0
  hdr "nodom0 $2"
  install -d -o $U -m 755 $BK; echo qubes8867 > $PASS; chown $U $PASS
  rm -f $BK/qubes-*
  V=e2e-reply8867-vm
  qvm-check -q $V 2>/dev/null && qvm-remove -f $V
  run qvm-create -l red $V
  asuser timeout 900 qvm-backup --yes --passphrase-file $PASS $BK $V
  f=$(ls -t $BK/qubes-* | head -1); ls -la $BK
  run qvm-remove -f $V
  echo y | asuser timeout 900 qvm-backup-restore --passphrase-file $PASS "$f"
  run qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE,LABEL $V
  run qvm-remove -f $V; rm -f "$f"
  ;;
integ)  # the new integration tests, the way openQA runs them (qubesd stopped, tests as root)
  hdr "integ $2"
  unfixture
  run systemctl stop qubesd
  cd $D/tests && run env HOME=/root timeout 3600 python3 $D/run_integ.py test_100_backup_dom0_no_restore \
      test_101_backup_dom0_to_dom0_home test_102_backup_dom0_root_owned_file test_103_backup_dom0_immutable_file 2>&1 | grep -v -E '^\s*$'
  run systemctl start qubesd; sleep 2; run systemctl is-active qubesd
  echo "--- leftovers:"; ls -d $H/home-restore-* $H/test-inst-* /var/tmp/test-backup 2>&1 | head
  ;;
mutant)  # check that test_102 catches a restore that leaves files owned by root (restore.py chown disabled)
  hdr mutant
  unfixture
  R=$(python3 -c 'import qubesadmin.backup.restore as r; print(r.__file__)')
  cp -a $R $D/restore.py.orig; run sha256sum $R
  python3 - "$R" <<'PY'
import sys
p = sys.argv[1]; s = open(p).read()
old = "retcode = subprocess.call(['sudo', 'chown', '-R',"
assert s.count(old) == 1, "pattern not found"
open(p, "w").write(s.replace(old, "retcode = 0 and subprocess.call(['sudo', 'chown', '-R',"))
print("mutant applied: restore no longer chowns home-restore-*")
PY
  run systemctl stop qubesd
  cd $D/tests && run env HOME=/root timeout 1800 python3 $D/run_integ.py test_102_backup_dom0_root_owned_file 2>&1 | grep -v -E '^\s*$'
  cp -a $D/restore.py.orig $R; run sha256sum $R
  run sh -c 'rpm -V python3-qubesadmin; echo rpm-V-exit=$?'
  run systemctl start qubesd; sleep 2; run systemctl is-active qubesd
  ;;
cleanup)
  [ -e $IMM ] && chattr -i $IMM
  rm -rf $H/r8867-ordinary.txt $H/r8867-link $H/r8867-root-owned.txt $H/r8867-root-dir $IMM $BK $PASS /etc/qubes/backup/qubes-manager-backup-tmp.conf /var/tmp/r8867-info_as_manager.py
  ls -d $H/home-restore-* 2>/dev/null
  qvm-check -q e2e-reply8867-vm 2>/dev/null && qvm-remove -f e2e-reply8867-vm
  echo cleanup done
  ;;
*) echo "unknown: $1"; exit 2 ;;
esac
