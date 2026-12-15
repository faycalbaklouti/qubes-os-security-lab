#!/bin/bash
set -u
ARM="${1:?usage: run-vm-arm.sh <base|pr|rev> <template>}"
TPL="${2:?usage: run-vm-arm.sh <base|pr|rev> <template>}"
L="/root/e2e-pr49/logs"
mkdir -p "$L"
exec > >(tee "$L/vm-$ARM.log") 2>&1

echo "== VM arm=$ARM template=$TPL start $(date -u +%FT%TZ)"
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) hostname=$(hostname) uname=$(uname -r) xen=$(xl info | awk '/xen_version/{print $3}') dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
echo "dom0 libvchan: $(rpm -q qubes-libvchan-xen) sha256=$(sha256sum /usr/lib64/libvchan-xen.so.1 | awk '{print $1}')"

if [ "$ARM" = "base" ]; then
  CASES="
b1 $TPL 6.18.64-1.fc41 240
b2 $TPL 6.18.64-1.fc41-v49evtchn-r 150
"
elif [ "$ARM" = "pr" ]; then
  CASES="
p1 $TPL 6.18.64-1.fc41-v49evtchn-r 240
p2 $TPL 6.18.64-1.fc41-v49stock-r 240
p3 $TPL 6.18.64-1.fc41 240
p4 $TPL 6.18.64-1.fc41-v49evtchn 240
"
elif [ "$ARM" = "rev" ]; then
  CASES="
r1 $TPL 6.18.64-1.fc41 240
r2 $TPL 6.18.64-1.fc41-v49evtchn-r 150
"
else
  echo "unknown arm $ARM"; exit 2
fi

ensure_peer() {
  qvm-check -q --running e2e-v49-peer || qvm-start -q e2e-v49-peer
}

exec 3<<<"$CASES"
while read -u 3 tag tpl kern qto; do
  [ -z "$tag" ] && continue
  v="e2e-v49-$tag"
  echo
  echo "=== $v (arm=$ARM): template=$tpl kernel=$kern qrexec_timeout=$qto"
  qvm-check -q "$v" 2>/dev/null && { qvm-kill "$v" 2>/dev/null || true; qvm-remove -f "$v"; }
  qvm-create -q -C AppVM -t "$tpl" -l red --prop netvm= --prop kernel="$kern" \
    --prop memory=500 --prop maxmem=900 --prop vcpus=2 --prop qrexec_timeout="$qto" "$v"
  qvm-tags "$v" add e2e-v49

  s=$(date +%s)
  timeout $((qto + 40)) qvm-start "$v"
  rc=$?
  e=$(date +%s)
  echo "qvm-start exit=$rc after $((e - s)) s"

  if [ "$rc" != 0 ]; then
    echo "qube state: $(qvm-ls --raw-data --fields state "$v")"
    echo "-- console tail (/var/log/xen/console/guest-$v.log):"
    grep -aE 'xen_evtchn|xen_privcmd|qubes-sysinit|qubes-db|qubes-qrexec|Timed out|Failed' \
      "/var/log/xen/console/guest-$v.log" 2>/dev/null | tail -20 || true
    tail -15 "/var/log/xen/console/guest-$v.log" 2>/dev/null || true
    qvm-kill "$v" 2>/dev/null || true
    qvm-remove -f "$v" 2>/dev/null || true
    continue
  fi

  timeout 90 qvm-run -q -u root --pass-io "$v" 'bash -s' <<'EOF'
echo "guest boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) cmdline_privcmd=$(grep -o "xen_privcmd[^ ]*" /proc/cmdline || echo restricted)"
echo "xen_evtchn: path=$(modinfo -F filename xen_evtchn) sig=$(modinfo -F signer xen_evtchn || true) taint=$(cat /sys/module/xen_evtchn/taint)"
echo "libvchan: $(rpm -q qubes-libvchan-xen) sha256=$(sha256sum /usr/lib64/libvchan-xen.so.1 | awk '{print $1}')"
echo "qubesdb-read /name: $(qubesdb-read /name)"
echo "gui-agent: $(systemctl is-active qubes-gui-agent); Xorg: $(pgrep -x Xorg >/dev/null && echo running || echo not-running)"
for p in qrexec-agent qubesdb-daemon qubes-gui; do
  pid=$(pgrep -o -x "$p")
  [ -n "$pid" ] || continue
  xen_fds=$(ls -l /proc/$pid/fd 2>/dev/null | grep -o "/dev/xen/[a-z]*" | sort | uniq -c | tr -s " " | tr "\n" ",")
  ep_cnt=$(ls -l /proc/$pid/fd 2>/dev/null | grep -c "eventpoll" || true)
  xb_cnt=$(ls -l /proc/$pid/fd 2>/dev/null | grep -c "/dev/xen/xenbus" || true)
  echo "$p pid $pid: /dev/xen fds: ${xen_fds:-none} | eventpoll_fds=$ep_cnt xenbus_fds=$xb_cnt"
done
mkdir -p /usr/local/etc/qubes-rpc
printf "#!/bin/sh\nwc -c\n" > /usr/local/etc/qubes-rpc/test.V49Count
chmod +x /usr/local/etc/qubes-rpc/test.V49Count
sync
EOF

  echo "-- GUI window from $v (the qube's GUI agent uses this libvchan)"
  pkill -u user -f '[x]ss-lock|[x]fce4-screensaver' || true
  su - user -c 'DISPLAY=:0 timeout 10 xset s off -dpms; DISPLAY=:0 timeout 10 xset s reset' 2>/dev/null || true
  qvm-run -q "$v" "xterm -T V49-VMGUI-$tag -e sleep 25" </dev/null >/dev/null 2>&1 &
  sleep 8
  wins=$(su - user -c 'DISPLAY=:0 timeout 10 wmctrl -l' 2>/dev/null | grep "V49-VMGUI-$tag")
  echo "dom0 window for $v: ${wins:-none}"
  echo "VM_GUI_WINDOW_OPEN_FOR_SCREENSHOT tag=$tag"
  sleep 3

  echo "-- waiting-state check (vchan-wait-test): fds at init (t=2s), then kill peer at t=4s"
  ensure_peer
  peer_domid=$(qvm-prefs e2e-v49-peer xid)
  echo "peer e2e-v49-peer domid=$peer_domid"
  qvm-run -q --pass-io "$v" 'bash -s' <<EOF &
timeout 25 /usr/bin/vchan-wait-test $peer_domid 4949 > /tmp/vwt.out 2>&1 &
wpid=\$!
sleep 2
cpid=\$(pgrep -P \$wpid -x vchan-wait-test || echo \$wpid)
echo "vchan-wait-test t=2s pid=\$cpid /dev/xen fds: \$(ls -l /proc/\$cpid/fd 2>/dev/null | grep -o '/dev/xen/[a-z]*' | sort | uniq -c | tr -s ' ' | tr '\n' ',') | eventpoll=\$(ls -l /proc/\$cpid/fd 2>/dev/null | grep -c eventpoll || true) xenbus=\$(ls -l /proc/\$cpid/fd 2>/dev/null | grep -c /dev/xen/xenbus || true)"
sleep 12
if kill -0 \$cpid 2>/dev/null; then
  echo "vchan-wait-test t=14s pid=\$cpid /dev/xen fds: \$(ls -l /proc/\$cpid/fd 2>/dev/null | grep -o '/dev/xen/[a-z]*' | sort | uniq -c | tr -s ' ' | tr '\n' ',')"
fi
wait \$wpid
wrc=\$?
echo "vchan-wait-test exit=\$wrc (124=timeout 25s)"
sed 's/^/  vwt: /' /tmp/vwt.out
EOF
  vw_job=$!
  sleep 4
  qvm-kill e2e-v49-peer >/dev/null 2>&1
  echo "peer killed for waiting-state check at $(date -u +%T)"
  wait "$vw_job"

  echo "-- connected peer-death check: $v -> e2e-v49-peer test.V49Hold, kill peer after 6 s"
  ensure_peer
  qvm-run -q --pass-io "$v" 'bash -s' <<'EOF' &
s=$(date +%s)
timeout 60 qrexec-client-vm e2e-v49-peer test.V49Hold </dev/null >/tmp/hold.out 2>&1
rc=$?
e=$(date +%s)
echo "caller exit=$rc after $((e - s)) s (124 = still waiting at 60 s)"
sed "s/^/  out: /" /tmp/hold.out
EOF
  hold_job=$!
  sleep 6
  qvm-kill e2e-v49-peer >/dev/null 2>&1
  echo "peer killed at $(date -u +%T)"
  wait "$hold_job"

  echo "-- normal call after peer restart ($v -> e2e-v49-peer test.V49Count, 3 MB)"
  ensure_peer
  qvm-run -q --pass-io "$v" 'head -c 3000000 /dev/zero | timeout 60 qrexec-client-vm e2e-v49-peer test.V49Count; echo "fwd_3MB exit=$?"'

  echo "-- reverse call (vchan client role in $v): e2e-v49-peer -> $v test.V49Count, 3 MB"
  qvm-run -q --pass-io e2e-v49-peer "head -c 3000000 /dev/zero | timeout 60 qrexec-client-vm $v test.V49Count; echo rev_3MB exit=\$?"

  echo "-- qvm-copy from $v to e2e-v49-peer (4 MB)"
  qvm-run -q --pass-io "$v" 'head -c 4000000 /dev/urandom > /tmp/vcopy.bin && sha256sum /tmp/vcopy.bin && timeout 60 qvm-copy-to-vm e2e-v49-peer /tmp/vcopy.bin && echo "vm qvm-copy exit=0"'
  qvm-run -q --pass-io e2e-v49-peer "sha256sum /home/user/QubesIncoming/$v/vcopy.bin"

  echo "-- dom0 -> qube calls: $(for i in 1 2 3 4 5; do timeout 30 qvm-run -q --pass-io "$v" true && echo -n "ok "; done)"

  s=$(date +%s)
  qvm-shutdown --wait --timeout 90 "$v"
  echo "shutdown exit=$? after $(($(date +%s) - s)) s"
  qvm-remove -f "$v"
done

qvm-shutdown --wait --timeout 90 e2e-v49-peer 2>/dev/null || qvm-kill e2e-v49-peer 2>/dev/null || true
echo "dom0 top at the end of the VM arm:"
top -b -n 2 -d 4 -o %CPU -w 160 | awk '/^top -/{n++} n==2' | head -12
echo "== VM arm=$ARM done $(date -u +%FT%TZ)"
