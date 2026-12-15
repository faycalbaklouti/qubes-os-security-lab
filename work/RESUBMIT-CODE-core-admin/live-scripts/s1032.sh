#!/bin/bash
# QubesOS/qubes-core-admin#1032: only dom0 may change backup-restore-* tags (qubes-issues#11358 scenario included)
. /root/completion-20261212/RESUBMIT-CODE-core-admin/lib.sh
LABEL=$1
SRC=e2e-rcca-src STORE=e2e-rcca-store MGMT=e2e-rcca-mgmt TGT=e2e-rcca-tgt
L=$D/logs/s1032-$LABEL; rm -rf $L; mkdir -p $L
exec > >(tee -a $L/dom0.log) 2>&1
PW=$D/bk.pass; echo rcca-test > $PW
say "run $LABEL"
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"; rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin; uname -r
P=$(python3 -c 'import qubes,os;print(os.path.dirname(qubes.__file__))')
echo "installed qubes/ext/admin.py sha256 $(sha256sum $P/ext/admin.py | cut -d' ' -f1): $(grep -A7 '^PROTECTED_TAG_PREFIXES' $P/ext/admin.py | tr -d ' \n')"
echo "management_dispvm=$(qubes-prefs management_dispvm), its template $(qvm-prefs $(qubes-prefs management_dispvm) template)"
qvm-check -q $STORE 2>/dev/null || mk $STORE -C AppVM -t $T --prop netvm=
qvm-check -q $TGT 2>/dev/null || mk $TGT -C AppVM -t $T --prop netvm=
qvm-check -q $MGMT 2>/dev/null || mk $MGMT -C AppVM -t $T --prop netvm=
qvm-tags $TGT add backup-restore-in-progress
qvm-tags $MGMT add backup-restore-mgmt
qvm-check -q --running $STORE || startq $STORE
qvm-check -q --running $MGMT || startq $MGMT

say "A. tag calls from $MGMT, a qube tagged backup-restore-mgmt like the restore disposable, on $TGT (tagged backup-restore-in-progress)"
for tag in backup-restore-mgmt backup-restore-storage work backup; do
  out=$(qvm-run -p --no-gui $MGMT "qvm-tags $TGT add $tag 2>&1; echo exit=\$?" 2>&1 | tr '\n' ' ')
  echo "    $MGMT: qvm-tags $TGT add $tag -> $out"
done
echo "    tags of $TGT now: $(qvm-tags $TGT list | tr '\n' ' ')"
out=$(qvm-run -p --no-gui $MGMT "qvm-tags $TGT del backup-restore-in-progress 2>&1; echo exit=\$?" 2>&1 | tr '\n' ' ')
echo "    $MGMT: qvm-tags $TGT del backup-restore-in-progress -> $out"
echo "    dom0 removes the added tags:"; for tag in backup-restore-mgmt backup-restore-storage work backup; do qvm-tags $TGT del $tag 2>/dev/null && echo "      dom0 removed $tag"; done
qvm-tags $TGT add backup-restore-in-progress 2>/dev/null
echo "    tags of $TGT after cleanup: $(qvm-tags $TGT list | tr '\n' ' ')"

say "B. qubes-issues#11358: a backup whose qube carries backup-restore-mgmt, restored with --paranoid-mode from dom0"
qvm-kill $SRC >/dev/null 2>&1; qvm-remove -f $SRC >/dev/null 2>&1
mk $SRC -C AppVM -t $T --prop netvm=
qvm-tags $SRC add backup-restore-mgmt; qvm-tags $SRC add work
echo "    tags of $SRC before the backup: $(qvm-tags $SRC list | tr '\n' ' ')"
r $STORE 'rm -rf /home/user/bk; mkdir -p /home/user/bk; chown user:user /home/user/bk'
qvm-backup --yes --passphrase-file $PW -d $STORE /home/user/bk $SRC 2>&1 | tail -2; echo "    backup exit ${PIPESTATUS[0]}"
F=$(qvm-run -p --no-gui $STORE 'ls -1t /home/user/bk | head -1'); echo "    backup file in $STORE: $F"
qvm-remove -f $SRC >/dev/null; echo "    removed: $(qvm-check $SRC 2>&1)"
echo "    qvm-backup-restore --paranoid-mode --auto-close -p <passphrase file> -d $STORE /home/user/bk/$F"
timeout 1800 qvm-backup-restore --paranoid-mode --auto-close -p $PW -d $STORE /home/user/bk/$F > $L/restore.out 2>&1 &
RPID=$!
for i in $(seq 1 120); do qvm-check -q --running disp-backup-restore 2>/dev/null && break; sleep 5; done
echo "    lab only: the dom0 X server runs only the login greeter, so start the GUI daemon for disp-backup-restore (qubes.WaitForSession needs it)"
DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0 timeout 120 qvm-start-daemon disp-backup-restore > $L/start-daemon.out 2>&1
wait $RPID; rc=$?
grep -v -E '^\s*$' $L/restore.out | tail -25 | sed 's/^/      /'
echo "    restore exit $rc"
echo "    tags of the restored $SRC: $(qvm-tags $SRC list 2>&1 | tr '\n' ' ')"
echo "    qubes tagged backup-restore-mgmt now: $(qvm-ls --raw-data -O name,tags | grep backup-restore-mgmt | cut -d'|' -f1 | tr '\n' ' ')"

say "C. what the restored $SRC may do through the Admin API"
startq $SRC
out=$(qvm-run -p --no-gui $SRC 'qvm-ls --raw-list 2>&1 | head -2; echo "qubes listed: $(qvm-ls --raw-list 2>/dev/null | wc -l)"' 2>&1 | tr '\n' ' ')
echo "    $SRC: qvm-ls --raw-list -> $out"
TPL=$(qvm-prefs $SRC template)
out=$(qvm-run -p --no-gui $SRC "python3 -c 'import qubesadmin; qubesadmin.Qubes().add_new_vm(\"AppVM\", \"e2e-rcca-made\", \"red\", template=\"$TPL\")' > /tmp/create.out 2>&1; echo exit=\$?; tail -1 /tmp/create.out" 2>&1 | tr '\n' ' ')
echo "    $SRC: admin.vm.Create.AppVM e2e-rcca-made (Python Admin API) -> $out"
echo "    in dom0: $(qvm-check e2e-rcca-made 2>&1) $(qvm-tags e2e-rcca-made list 2>/dev/null | grep created-by | tr '\n' ' ')"
qvm-remove -f e2e-rcca-made >/dev/null 2>&1
qvm-shutdown --wait -q $SRC; qvm-remove -f $SRC >/dev/null 2>&1

if [ "$LABEL" = stock ]; then
  say "D. the calls a paranoid restore makes when started from a qube other than dom0, under this system's policy"
  for svc in qubes.RegisterBackupLocation qubes.VMShell qubes.VMExec+true; do
    out=$(qvm-run -p --no-gui $MGMT "timeout 60 qrexec-client-vm $STORE $svc </dev/null 2>&1; echo exit=\$?" 2>&1 | tr '\n' ' ')
    echo "    $MGMT -> $STORE $svc: $out"
  done
fi
say "end $LABEL"
