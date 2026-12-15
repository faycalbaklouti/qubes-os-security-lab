#!/bin/bash
# EXP-U23 finding 01: a paranoid-mode restore keeps a restored qube's default_dispvm pointing at an
# existing disposable template that is not part of the backup. Run as root in the lab u23 dom0
# (private nested Qubes OS 4.3.2 lab on aws3; KSM on at L0). Usage: paranoid_e2e.sh <phase> [label]
set -u
D=/root/completion-20261212/EXP-U23
F=$D/f01
mkdir -p $F
PH=${1:?phase}
LABEL=${2:-}
exec > >(tee -a $F/$PH${LABEL:+-$LABEL}.log) 2>&1
echo "=== $PH $LABEL start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
SEC=$(cat $D/secret.txt)
PASS=$F/backup-pass
STORE=e2e-u23-store
EXT=/usr/lib/python3.13/site-packages/qubes/ext/backup_restore.py
wait_qubesd() { for i in $(seq 60); do qvm-ls --raw-list >/dev/null 2>&1 && return 0; sleep 2; done; return 1; }
case $PH in
desktop)
  # Lab tuning: this nested lab boots qubes slowly, so stop the qubes F01 does not use and give the qubes
  # it starts more time to answer (qrexec_timeout is cloned into disposables).
  for v in e2e-u23-rmgmt e2e-u23-out1 sys-audio sys-gui; do qvm-shutdown --wait --timeout 120 $v; done
  for v in default-mgmt-dvm e2e-u23-out-dvm; do qvm-prefs $v qrexec_timeout 600; done
  # The paranoid restore runs its progress in an xterm inside the restore disposable and waits for the
  # disposable's GUI session, so dom0 needs a logged-in desktop (the lab only had the greeter).
  groupadd -f autologin; usermod -aG autologin user
  mkdir -p /etc/lightdm/lightdm.conf.d
  printf '[Seat:*]\nautologin-user=user\nautologin-session=xfce\n' > /etc/lightdm/lightdm.conf.d/50-u23-autologin.conf
  systemctl restart lightdm
  for i in $(seq 90); do pgrep -u user -x xfce4-session >/dev/null && break; sleep 2; done
  sleep 10
  pgrep -a -u user -f 'xfce4-session|qvm-start-daemon' | cut -c1-120
  ;;
setup)
  rpm -q qubes-core-dom0 qubes-core-admin-client qubes-core-qrexec-dom0
  echo "u23-backup-passphrase-$SEC" > $PASS; chmod 600 $PASS
  qvm-check -q $STORE 2>/dev/null || qvm-create -C AppVM -t fedora-44-xfce -l gray $STORE
  qvm-prefs $STORE netvm ''
  qvm-start --skip-if-running $STORE
  qvm-check -q e2e-u23-bk1 2>/dev/null && qvm-remove -f e2e-u23-bk1
  qvm-create -C AppVM -t fedora-44-xfce -l red e2e-u23-bk1
  qvm-prefs e2e-u23-bk1 netvm ''
  qvm-prefs e2e-u23-bk1 guivm dom0
  qvm-prefs e2e-u23-bk1 audiovm dom0
  qvm-prefs e2e-u23-bk1 qrexec_timeout 600
  qvm-prefs e2e-u23-bk1 default_dispvm e2e-u23-out-dvm
  qvm-start e2e-u23-bk1
  qvm-run -p -u root e2e-u23-bk1 'cat > /rw/config/rc.local && chmod 755 /rw/config/rc.local && cat /rw/config/rc.local' < $F/rc.local
  qvm-shutdown --wait e2e-u23-bk1
  echo "--- the qube that goes into the backup"
  qvm-prefs e2e-u23-bk1 | grep -E '^(default_dispvm|netvm|template|label) '
  qvm-run -p $STORE 'rm -rf /home/user/u23bk; mkdir -p /home/user/u23bk' </dev/null
  qvm-backup --yes --passphrase-file $PASS -d $STORE /home/user/u23bk e2e-u23-bk1 </dev/null
  qvm-run -p $STORE 'ls -la /home/user/u23bk' </dev/null
  qvm-remove -f e2e-u23-bk1
  echo "--- e2e-u23-bk1 removed from the host; e2e-u23-out-dvm (a host disposable template, not in the backup):"
  qvm-prefs e2e-u23-out-dvm | grep -E '^(template_for_dispvms|guivm|netvm) '
  ;;
restore)
  rpm -q qubes-core-dom0 qubes-core-admin-client
  sha256sum $EXT
  qvm-check -q e2e-u23-bk1 2>/dev/null && qvm-remove -f e2e-u23-bk1
  BK=$(qvm-run -p $STORE 'ls /home/user/u23bk | head -1' </dev/null)
  echo "backup file: $BK"
  echo "global defaults: default_dispvm=$(qubes-prefs default_dispvm) default_guivm=$(qubes-prefs default_guivm) default_audiovm=$(qubes-prefs default_audiovm)"
  echo "+ restore_nogui.py (= qvm-backup-restore, progress window replaced by sh) --paranoid-mode --auto-close --passphrase-file $PASS -d $STORE /home/user/u23bk/$BK"
  python3 $D/restore_nogui.py --paranoid-mode --auto-close --passphrase-file $PASS -d $STORE /home/user/u23bk/$BK </dev/null
  echo "restore exit=$?"
  echo "--- restored qube"
  if ! qvm-check -q e2e-u23-bk1 2>/dev/null; then echo "ERROR: e2e-u23-bk1 was not restored"; exit 1; fi
  qvm-prefs e2e-u23-bk1 | grep -E '^(default_dispvm|netvm|template|label) '
  qvm-tags e2e-u23-bk1 list | tr '\n' ' '; echo
  echo "--- start the restored qube; its start script asks for a disposable of its default_dispvm"
  qvm-start e2e-u23-bk1
  for i in $(seq 90); do qvm-run -p e2e-u23-bk1 'grep -q "exit=" /home/user/u23-dvm-read.txt 2>/dev/null' </dev/null && break; sleep 5; done
  echo "--- what the restored qube's start script got:"
  qvm-run -p e2e-u23-bk1 'cat /home/user/u23-dvm-read.txt' </dev/null
  if qvm-run -p e2e-u23-bk1 'cat /home/user/u23-dvm-read.txt' </dev/null | grep -q "DVMSECRET$SEC"; then
    echo "RESULT($LABEL): the restored qube READ the marker from the private volume of host disposable template e2e-u23-out-dvm"
  else
    echo "RESULT($LABEL): the restored qube did NOT get the marker"
  fi
  qvm-shutdown --wait e2e-u23-bk1
  ;;
normal-restore)
  qvm-check -q e2e-u23-bk1 2>/dev/null && qvm-remove -f e2e-u23-bk1
  BK=$(qvm-run -p $STORE 'ls /home/user/u23bk | head -1' </dev/null)
  qvm-backup-restore --passphrase-file $PASS -d $STORE /home/user/u23bk/$BK </dev/null
  echo "restore exit=$?"
  qvm-prefs e2e-u23-bk1 | grep -E '^(default_dispvm|netvm|template|label) '
  qvm-remove -f e2e-u23-bk1
  ;;
setup-reg)
  # regression: a backup that holds its own disposable template keeps that reference in paranoid mode
  for v in e2e-u23-bk2 e2e-u23-bkdvm; do qvm-check -q $v 2>/dev/null && qvm-remove -f $v; done
  qvm-create -C AppVM -t fedora-44-xfce -l orange e2e-u23-bkdvm
  qvm-prefs e2e-u23-bkdvm netvm ''
  qvm-prefs e2e-u23-bkdvm guivm dom0; qvm-prefs e2e-u23-bkdvm audiovm dom0; qvm-prefs e2e-u23-bkdvm qrexec_timeout 600
  qvm-prefs e2e-u23-bkdvm template_for_dispvms True
  qvm-start e2e-u23-bkdvm
  qvm-run -p e2e-u23-bkdvm 'echo BKDVM-OWN-MARKER > /home/user/u23-dvm-secret; sync; cat /home/user/u23-dvm-secret' </dev/null
  qvm-shutdown --wait e2e-u23-bkdvm
  qvm-create -C AppVM -t fedora-44-xfce -l red e2e-u23-bk2
  qvm-prefs e2e-u23-bk2 netvm ''
  qvm-prefs e2e-u23-bk2 guivm dom0; qvm-prefs e2e-u23-bk2 audiovm dom0; qvm-prefs e2e-u23-bk2 qrexec_timeout 600
  qvm-prefs e2e-u23-bk2 default_dispvm e2e-u23-bkdvm
  qvm-start e2e-u23-bk2
  qvm-run -p -u root e2e-u23-bk2 'cat > /rw/config/rc.local && chmod 755 /rw/config/rc.local' < $F/rc.local
  qvm-shutdown --wait e2e-u23-bk2
  qvm-run -p $STORE 'rm -rf /home/user/u23bk2; mkdir -p /home/user/u23bk2' </dev/null
  qvm-backup --yes --passphrase-file $PASS -d $STORE /home/user/u23bk2 e2e-u23-bkdvm e2e-u23-bk2 </dev/null
  qvm-remove -f e2e-u23-bk2; qvm-remove -f e2e-u23-bkdvm
  ;;
restore-reg)
  sha256sum $EXT
  for v in e2e-u23-bk2 e2e-u23-bkdvm; do qvm-check -q $v 2>/dev/null && qvm-remove -f $v; done
  BK=$(qvm-run -p $STORE 'ls /home/user/u23bk2 | head -1' </dev/null)
  python3 $D/restore_nogui.py --paranoid-mode --auto-close --passphrase-file $PASS -d $STORE /home/user/u23bk2/$BK </dev/null
  echo "restore exit=$?"
  qvm-prefs e2e-u23-bk2 | grep -E '^(default_dispvm|netvm) '
  qvm-prefs e2e-u23-bkdvm | grep -E '^(template_for_dispvms) '
  qvm-start e2e-u23-bk2
  for i in $(seq 90); do qvm-run -p e2e-u23-bk2 'grep -q "exit=" /home/user/u23-dvm-read.txt 2>/dev/null' </dev/null && break; sleep 5; done
  qvm-run -p e2e-u23-bk2 'cat /home/user/u23-dvm-read.txt' </dev/null
  qvm-shutdown --wait e2e-u23-bk2
  ;;
swap-patched)
  [ -f $F/backup_restore.py.stock ] || cp -p $EXT $F/backup_restore.py.stock
  sha256sum $F/backup_restore.py.stock $F/backup_restore.py.patched
  cp $F/backup_restore.py.patched $EXT
  rm -f /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/backup_restore*.pyc
  systemctl restart qubesd; wait_qubesd && echo qubesd-up
  sha256sum $EXT
  ;;
swap-stock)
  cp -p $F/backup_restore.py.stock $EXT
  rm -f /usr/lib/python3.13/site-packages/qubes/ext/__pycache__/backup_restore*.pyc
  systemctl restart qubesd; wait_qubesd && echo qubesd-up
  sha256sum $EXT
  rpm -V qubes-core-dom0 | grep -E 'backup_restore' || echo "rpm -V: backup_restore.py matches the package"
  ;;
esac
echo "=== $PH $LABEL end $(date -u +%FT%TZ)"