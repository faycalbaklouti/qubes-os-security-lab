#!/bin/bash
set -u
L=/root/completion-20261212/EXP-U54-BSD-GUESTS
cd "$L" || exit 1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" < /dev/null; echo "[rc=$?]"; }
LIN=e2e-u54-lin; OB=e2e-u54-obsd; POL=/etc/qubes/policy.d/20-e2e-u54.policy

say "normal copy again (the first tree held a link to /etc/passwd, which the Linux sender itself refuses to send)"
run cat /proc/sys/kernel/random/boot_id
run date -u
printf 'qubes.Filecopy * %s %s allow\n' $LIN $OB > $POL
run qvm-run -p $LIN 'rm -rf u54n; mkdir -p u54n/dir && echo hello > u54n/plain.txt && cp /bin/true u54n/suid-bin && chmod 4755 u54n/suid-bin && ln -s plain.txt u54n/rel-link && echo inner > u54n/dir/inner && ls -la u54n'
run qvm-run -p $LIN "qrexec-client-vm $OB qubes.Filecopy /usr/lib/qubes/qfile-agent u54n; echo sender-rc=\$?"
run qvm-run -p $OB 'ls -laR ~/QubesIncoming/e2e-u54-lin/u54n; cat ~/QubesIncoming/e2e-u54-lin/u54n/plain.txt; mount | grep " /rw "'
say "the same tree a second time is refused (files are created with O_EXCL)"
run qvm-run -p $LIN "qrexec-client-vm $OB qubes.Filecopy /usr/lib/qubes/qfile-agent u54n; echo sender-rc=\$?"
say "the user's own qvm-copy from the OpenBSD qube (guide check 4), as shipped"
printf 'qubes.Filecopy * %s @default allow target=%s\n' $OB $LIN >> $POL
run qvm-run -p $OB 'echo from-openbsd > ~/note.txt; qvm-copy --without-progress ~/note.txt; echo "qvm-copy rc=$?"'
run qvm-run -p $LIN 'ls -la ~/QubesIncoming/ 2>&1 | head'
run rm -f $POL
echo "B3b-RESULT done"
