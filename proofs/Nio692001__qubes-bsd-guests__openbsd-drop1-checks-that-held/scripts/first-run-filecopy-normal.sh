#!/bin/bash
set -u
L=/root/audit
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
LIN=linux-test; OB=obsd-test; POL=/etc/qubes/policy.d/20-test.policy

say "normal copy again (the first tree held a link to /etc/passwd, which the Linux sender itself refuses to send)"
run cat /proc/sys/kernel/random/boot_id
run date -u
printf 'qubes.Filecopy * %s %s allow\n' $LIN $OB > $POL
run qvm-run -p $LIN 'rm -rf tree2; mkdir -p tree2/dir && echo hello > tree2/plain.txt && cp /bin/true tree2/suid-bin && chmod 4755 tree2/suid-bin && ln -s plain.txt tree2/rel-link && echo inner > tree2/dir/inner && ls -la tree2'
run qvm-run -p $LIN "qrexec-client-vm $OB qubes.Filecopy /usr/lib/qubes/qfile-agent tree2; echo sender-rc=\$?"
run qvm-run -p $OB 'ls -laR ~/QubesIncoming/linux-test/tree2; cat ~/QubesIncoming/linux-test/tree2/plain.txt; mount | grep " /rw "'
say "the same tree a second time is refused (files are created with O_EXCL)"
run qvm-run -p $LIN "qrexec-client-vm $OB qubes.Filecopy /usr/lib/qubes/qfile-agent tree2; echo sender-rc=\$?"
say "the user's own qvm-copy from the OpenBSD qube (guide check 4), as shipped"
printf 'qubes.Filecopy * %s @default allow target=%s\n' $OB $LIN >> $POL
run qvm-run -p $OB 'echo from-openbsd > ~/note.txt; qvm-copy --without-progress ~/note.txt; echo "qvm-copy rc=$?"'
run qvm-run -p $LIN 'ls -la ~/QubesIncoming/ 2>&1 | head'
run rm -f $POL
echo "B3b-RESULT done"
