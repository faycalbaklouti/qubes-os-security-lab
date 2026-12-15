#!/bin/bash
# EXP-U27-ver: copy a run's capture and probe log out of the qubes again. The files live in the qubes'
# private volumes, so this also works after the lab's dom0 was rebooted. usage: refetch.sh RUN...
set -u
W=/srv/e2e/runs/EXP-U27-ver; D0=/srv/e2e/lab-u27v/d0; Q=/home/user/u27v
for RUN in "$@"; do
  O=$W/out/$RUN; [ -d $O ] || { echo "$RUN: no such run"; continue; }
  timeout 300 $D0 "timeout 240 qvm-run -p -u root e2e-u27v-up 'cat $Q/$RUN.pcap'" < /dev/null > $O/upstream.pcap.new
  timeout 200 $D0 "timeout 150 qvm-run -p -u root e2e-u27v-c1 'cat $Q/$RUN-probe.log'" < /dev/null > $O/probe-c1.log.new
  old=$(stat -c %s $O/upstream.pcap 2>/dev/null || echo 0); new=$(stat -c %s $O/upstream.pcap.new)
  if [ "$new" -gt "$old" ]; then mv $O/upstream.pcap.new $O/upstream.pcap; (cd $O && sha256sum upstream.pcap > upstream.pcap.sha256); echo "$RUN: upstream.pcap re-fetched ($old -> $new bytes) $(date -u +%FT%TZ)" | tee -a $O/refetch.txt; else rm -f $O/upstream.pcap.new; echo "$RUN: upstream.pcap kept ($old bytes; qube copy $new)"; fi
  old=$(stat -c %s $O/probe-c1.log 2>/dev/null || echo 0); new=$(stat -c %s $O/probe-c1.log.new)
  if [ "$new" -gt "$old" ]; then mv $O/probe-c1.log.new $O/probe-c1.log; echo "$RUN: probe-c1.log re-fetched ($old -> $new bytes) $(date -u +%FT%TZ)" | tee -a $O/refetch.txt; else rm -f $O/probe-c1.log.new; echo "$RUN: probe-c1.log kept ($old bytes; qube copy $new)"; fi
  python3 $W/verify-run.py $O
done
