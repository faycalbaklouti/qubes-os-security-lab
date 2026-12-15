#!/bin/bash
K=/root/completion-20261212/EXP-U34/198; LG=$K/logs; VM=e2e-u34-aud; L=$K/t200-flood-r44.log
D=$(qvm-prefs $VM xid)
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) #200 flood case, installed pacat-simple-vchan $(sha256sum /usr/bin/pacat-simple-vchan | cut -c1-16); qube $VM domid=$D" > $L
pkill -f "pacat-simple-vchan -l $D "; sleep 1
qvm-run -p --no-gui $VM '/tmp/l2pa_guest flood 500000' > $LG/200-flood-guest.log 2>&1 &
GP=$!; sleep 1.5
runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-200f.log 2>&1 &
sleep 2; PP=$(pgrep -u user -f "^/usr/bin/pacat-simple-vchan -l $D " | head -1)
R0=$(ps -o rss= -p $PP 2>/dev/null); MAX=${R0:-0}; T0=$(date +%s)
while kill -0 $GP 2>/dev/null; do
  r=$(ps -o rss= -p $PP 2>/dev/null); [ -n "$r" ] && [ "$r" -gt "$MAX" ] && MAX=$r
  [ $(( $(date +%s) - T0 )) -gt 900 ] && { echo "guest still sending after 900 s, stopped" >> $L; kill $GP; break; }
  sleep 0.2
done
wait $GP
echo "guest: $(grep -E 'SENT|RESULT|EXIT' $LG/200-flood-guest.log | tr '\n' ' ')" >> $L
echo "after $(( $(date +%s) - T0 )) s: pacat pid ${PP:-none} running: $(kill -0 ${PP:-0} 2>/dev/null && echo yes || echo no); RSS start ${R0:-?} kB, peak $MAX kB; pacat log lines $(wc -l < $LG/pacat-200f.log), 'Stream uncork' lines $(grep -c 'Stream uncork' $LG/pacat-200f.log), 'Stream cork' lines $(grep -c 'Stream cork' $LG/pacat-200f.log)" >> $L
pkill -f "pacat-simple-vchan -l $D "
echo FLOOD_DONE >> $L
