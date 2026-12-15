#!/bin/bash
# prog.sh <lab>...: install progress from the serial log
for lab in "$@"; do
  V=/srv/e2e/$lab/vm
  P=$(cat $V/qemu.pid 2>/dev/null); st=exited; [ -n "$P" ] && kill -0 $P 2>/dev/null && st=running
  echo "##### $lab $(date -u +%T) qemu=$st serial=$(stat -c %s $V/install-serial.log 2>/dev/null) disk=$(du -sh $V/$lab.qcow2 2>/dev/null | cut -f1)"
  tr -d '\r' < $V/install-serial.log 2>/dev/null | sed 's/\x1b\[[0-9;?]*[a-zA-Z]//g' | grep -a -v '^$' | grep -a -E 'anaconda|ickstart|rror|Installing|Running|Progress|Setting up|post-inst|Performing|Creating|Configuring|Warning|ks.cfg|Starting installer|\[x\]|\[!\]|\[ \]|Power|reboot|Installation|complete|addon|org_qubes' | tail -${N:-6} | cut -c1-180
done
