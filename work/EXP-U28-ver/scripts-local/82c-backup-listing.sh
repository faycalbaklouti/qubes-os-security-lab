#!/bin/bash
D=/root/e2e/u28v; B=$D/bk
{
echo; echo "######## addendum $(date -u +%FT%TZ): qvm-backup on 4.3.2 names the file qubes-<timestamp>, so the listing above looked for the wrong name"
for f in $B/c/qubes-2* $B/n/qubes-2*; do echo "--- $f ($(stat -c %s $f) bytes), members:"; tar -i -tvf $f | awk '{print "    " $3, $6}'; sha256sum $f; done
} >> $D/f02a.log 2>&1
tail -22 $D/f02a.log
qvm-check -q e2e-u28v-bk 2>/dev/null && { qvm-kill e2e-u28v-bk >/dev/null 2>&1; qvm-remove -f e2e-u28v-bk; echo "removed debug qube rc=$?"; }
rm -rf $B/dbg $B/dbg.out
echo "e2e-u28v qubes left: $(qvm-ls --raw-list | grep -c e2e-u28v)"
