#!/bin/bash
# QubesOS/qubes-core-admin#1032, second run: must keep working. A paranoid restore, started in dom0,
# of a backup whose qube has only an ordinary tag (the first run restored only a backup that carries
# backup-restore-mgmt).
. /root/completion-20261212/RESUBMIT-CODE-core-admin/lib.sh
LABEL=$1
SRC=e2e-rcca-src2 STORE=e2e-rcca-store
L=$D/logs/s1032n-$LABEL; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
PW=$D/bk.pass; echo rcca-test > $PW
say "run $LABEL"
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin; uname -r
P=$(python3 -c 'import qubes,os;print(os.path.dirname(qubes.__file__))')
echo "installed qubes/ext/admin.py sha256 $(sha256sum $P/ext/admin.py | cut -d' ' -f1); protected prefixes: $(python3 -c 'import qubes.ext.admin as a; print(" ".join(a.PROTECTED_TAG_PREFIXES))')"
echo "management_dispvm=$(qubes-prefs management_dispvm), its template $(qvm-prefs $(qubes-prefs management_dispvm) template)"
qvm-check -q $STORE 2>/dev/null || mk $STORE -C AppVM -t $T --prop netvm=
qvm-check -q --running $STORE || startq $STORE

say "N. a backup whose qube has only the ordinary tag work, restored with --paranoid-mode from dom0"
qvm-kill $SRC >/dev/null 2>&1; qvm-remove -f $SRC >/dev/null 2>&1
mk $SRC -C AppVM -t $T --prop netvm=
qvm-tags $SRC add work
echo "    tags of $SRC before the backup: $(qvm-tags $SRC list | tr '\n' ' ')"
r $STORE 'rm -rf /home/user/bk2; mkdir -p /home/user/bk2; chown user:user /home/user/bk2'
qvm-backup --yes --passphrase-file $PW -d $STORE /home/user/bk2 $SRC 2>&1 | tail -2; echo "    backup exit ${PIPESTATUS[0]}"
F=$(qvm-run -p --no-gui $STORE 'ls -1t /home/user/bk2 | head -1'); echo "    backup file in $STORE: $F"
qvm-remove -f $SRC >/dev/null; echo "    removed: $(qvm-check $SRC 2>&1)"
echo "    qvm-backup-restore --paranoid-mode --auto-close -p <passphrase file> -d $STORE /home/user/bk2/$F"
timeout 1800 qvm-backup-restore --paranoid-mode --auto-close -p $PW -d $STORE /home/user/bk2/$F > $L/restore.out 2>&1 &
RPID=$!
for i in $(seq 1 120); do qvm-check -q --running disp-backup-restore 2>/dev/null && break; kill -0 $RPID 2>/dev/null || break; sleep 5; done
echo "    lab only: the dom0 X server runs only the login greeter, so start the GUI daemon for disp-backup-restore (qubes.WaitForSession needs it)"
DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 timeout 120 qvm-start-daemon disp-backup-restore > $L/start-daemon.out 2>&1
wait $RPID; rc=$?
grep -v -E '^\s*$' $L/restore.out | tail -25 | sed 's/^/      /'
echo "    restore exit $rc"
echo "    tags of the restored $SRC: $(qvm-tags $SRC list 2>&1 | tr '\n' ' ')"
echo "    qubes with a backup-restore-* tag now: [$(qvm-ls --raw-data -O name,tags | grep backup-restore- | cut -d'|' -f1 | tr '\n' ' ')]"
echo "    disp-backup-restore after the restore: $(qvm-check disp-backup-restore 2>&1)"
echo "    qubesd log, permission lines for tag calls since the run began: $(journalctl -u qubesd --since "-20 min" --no-pager -o cat | grep -c "permission denied for call b'admin.vm.tag")"

say "the restored $SRC starts and has no restore rights"
startq $SRC
out=$(qvm-run -p --no-gui $SRC 'qvm-ls --raw-list >/dev/null 2>&1; echo "qvm-ls exit=$?; qubes listed: $(qvm-ls --raw-list 2>/dev/null | wc -l)"' 2>&1 | tr '\n' ' ')
echo "    $SRC: $out"
qvm-shutdown --wait -q $SRC; qvm-remove -f $SRC >/dev/null 2>&1
say "end $LABEL"
