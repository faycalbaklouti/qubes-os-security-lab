#!/bin/bash
K=/root/completion-20261212/EXP-U34/198; LG=$K/logs; VM=e2e-u34-aud2; L=$K/t200-flood-r44.log
mkdir -p $LG
{
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) (nested lab u34, KSM on at L0) #200 flood case on fresh qube $VM, installed pacat-simple-vchan $(sha256sum /usr/bin/pacat-simple-vchan | cut -c1-16)"
qvm-kill $VM >/dev/null 2>&1; qvm-remove -f $VM >/dev/null 2>&1
qvm-create -q -t fedora-44-xfce -l red --prop netvm= --prop memory=600 --prop maxmem=600 --prop audiovm=dom0 $VM
qvm-start --skip-if-running $VM; D=$(qvm-prefs $VM xid); echo "qube $VM domid=$D"
qvm-run -p -u root --no-gui $VM 'cat > /tmp/l2pa_guest && chmod 0755 /tmp/l2pa_guest' < $K/l2pa_guest
qvm-run -p -u user --no-gui $VM 'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user mask --runtime --now pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service >/dev/null 2>&1; pkill -9 -x pipewire; pkill -9 -x pipewire-pulse; pkill -9 -x wireplumber; sleep 0.5' < /dev/null
pkill -f "pacat-simple-vchan -l $D "; sleep 1
qvm-run -p --no-gui $VM '/tmp/l2pa_guest flood 500000' < /dev/null > $LG/200-flood-guest.log 2>&1 &
GP=$!; sleep 2
runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-200f.log 2>&1 &
sleep 2; PP=$(pgrep -u user -f "^/usr/bin/pacat-simple-vchan -l $D " | head -1)
R0=$(ps -o rss= -p $PP 2>/dev/null); MAX=${R0:-0}; T0=$(date +%s)
while kill -0 $GP 2>/dev/null; do
  r=$(ps -o rss= -p $PP 2>/dev/null); [ -n "$r" ] && [ "$r" -gt "$MAX" ] && MAX=$r
  [ $(( $(date +%s) - T0 )) -gt 600 ] && { echo "guest still sending after 600 s, stopped"; kill $GP; break; }
  sleep 0.5
done
wait $GP
echo "guest: $(grep -E 'CONNECTED|SENT|RESULT|EXIT' $LG/200-flood-guest.log | tr '\n' ' ')"
echo "after $(( $(date +%s) - T0 )) s: pacat pid ${PP:-none} running: $(kill -0 ${PP:-0} 2>/dev/null && echo yes || echo no); RSS start ${R0:-?} kB, peak $MAX kB; pacat log lines $(wc -l < $LG/pacat-200f.log), 'Stream uncork' lines $(grep -c 'Stream uncork' $LG/pacat-200f.log), 'Stream cork' lines $(grep -c 'Stream cork' $LG/pacat-200f.log)"
pkill -f "pacat-simple-vchan -l $D "
qvm-kill $VM >/dev/null 2>&1; sleep 2; qvm-remove -f $VM >/dev/null 2>&1
echo "FLOOD_DONE $(date -u +%FT%TZ)"
} > $L 2>&1
