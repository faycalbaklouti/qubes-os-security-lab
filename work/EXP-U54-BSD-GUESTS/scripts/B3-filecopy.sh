#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@"; echo "[rc=$?]"; }
LIN=e2e-u54-lin; OB=e2e-u54-obsd
POL=/etc/qubes/policy.d/20-e2e-u54.policy

say "policy for the test pair only"
printf 'qubes.Filecopy * %s %s allow\n' $LIN $OB > $POL
run cat $POL

say "normal copy from the Linux qube (guide check 4, other direction)"
run qvm-run -p $LIN 'rm -rf u54t; mkdir -p u54t/dir && echo hello > u54t/plain.txt && cp /bin/true u54t/suid-bin && chmod 4755 u54t/suid-bin && ln -s plain.txt u54t/rel-link && ln -s /etc/passwd u54t/abs-link && echo inner > u54t/dir/inner && ls -laR u54t'
run qvm-run -p $LIN "qrexec-client-vm $OB qubes.Filecopy /usr/lib/qubes/qfile-agent u54t; echo sender-rc=\$?"
run qvm-run -p $OB 'ls -laR ~/QubesIncoming; mount | grep -E " /rw |on / "; cat ~/QubesIncoming/e2e-u54-lin/u54t/plain.txt'

say "receiver process state during a transfer (sender pauses for 20 s in the middle of a file)"
qvm-run -p $LIN 'cat > craft.py' < craft.py; echo "[rc=$?]"
qvm-run -p $LIN "qrexec-client-vm $OB qubes.Filecopy /usr/bin/python3 /home/user/craft.py hold 20; echo sender-rc=\$?" > hold.out 2>&1 &
HP=$!
sleep 8
run qvm-run -p -u root $OB 'ps -axo pid,ppid,user,ruser,svuid,command | grep -E "[q]file-unpacker|PID"; for p in $(pgrep qfile-unpacker); do echo "--- fstat -p $p"; fstat -p $p | grep -E " (wd|root|text) |USER"; done; ls -di /rw/home/user/QubesIncoming/e2e-u54-lin; ls -la /rw/home/user/QubesIncoming/e2e-u54-lin'
wait $HP; cat hold.out

say "refusals the receiver must give (upstream unpacker behaviour)"
for c in parent absolute through-link; do
	echo "\$ (in $LIN) qrexec-client-vm $OB qubes.Filecopy python3 craft.py $c"
	qvm-run -p $LIN "qrexec-client-vm $OB qubes.Filecopy /usr/bin/python3 /home/user/craft.py $c; echo sender-rc=\$?" 2>&1
done
run qvm-run -p -u root $OB 'ls -la /rw/home/user/QubesIncoming/ /rw/home/user/QubesIncoming/e2e-u54-lin/; ls -la /rw/home/user/u54-escape /rw/home/user/QubesIncoming/u54-escape /tmp/u54-absolute /etc/u54-through 2>&1; tail -n 12 /var/log/messages | grep -i -E "qubes|qfile" '

say "a second qube that has no policy line is refused by dom0 (default policy asks; no GUI answer here)"
run qvm-run -p e2e-u54-fw "echo x > nopolicy.txt; timeout 20 qrexec-client-vm $OB qubes.Filecopy /usr/lib/qubes/qfile-agent nopolicy.txt; echo sender-rc=\$?"

say "services other qubes could ask for that this template does not have"
for s in qubes.OpenInVM qubes.OpenURL; do
	printf '%s * %s %s allow\n' $s $LIN $OB >> $POL
	echo "\$ (in $LIN) qrexec-client-vm $OB $s"
	qvm-run -p $LIN "echo https://example.org | timeout 20 qrexec-client-vm $OB $s /bin/cat; echo sender-rc=\$?" 2>&1
done
run rm -f $POL
echo "B3-RESULT done"
