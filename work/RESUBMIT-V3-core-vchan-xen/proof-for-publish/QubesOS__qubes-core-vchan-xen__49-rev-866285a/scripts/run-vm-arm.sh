#!/bin/bash
# One VM arm: fresh qubes on the arm's template with each VM kernel, then the
# boot, descriptor, peer-death (waiting and connected) and normal-use checks.
set -u
ARM="${1:?usage: run-vm-arm.sh <base|pr|prrfc|rev>}"
D=/root/e2e/RV3V49
L=$D/logs
TPL="rv3v49-t$ARM"
K=6.18.64-1.fc41
mkdir -p "$L"
exec > >(tee "$L/vm-$ARM.log") 2>&1

echo "== VM arm=$ARM template=$TPL start $(date -u +%FT%TZ)"
echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) uname=$(uname -r) xen=$(xl info | awk '/xen_version/{print $3}') dom0_ksm=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a)"
echo "dom0 libvchan: $(rpm -q qubes-libvchan-xen)"

case "$ARM" in
  base)  CASES="b1 $K 240
b2 $K-rv3-r 150
b3 $K-rv3ioctl-r 150" ;;
  pr)    CASES="p1 $K 240
p2 $K-rv3-r 240
p3 $K-rv3ioctl-r 240" ;;
  prrfc) CASES="f1 $K-rv3ioctl-r 240
f2 $K-rv3ioctl 240
f3 $K 240
f4 $K-rv3-r 240" ;;
  rev)   CASES="r1 $K 240
r2 $K-rv3-r 150" ;;
  *) echo "unknown arm $ARM"; exit 2 ;;
esac

ensure_peer() {
  qvm-check -q --running rv3v49-peer || qvm-start -q rv3v49-peer
}

exec 3<<<"$CASES"
while read -u 3 tag kern qto; do
  [ -z "$tag" ] && continue
  v="rv3v49-$tag"
  echo
  echo "=== $v (arm=$ARM): template=$TPL kernel=$kern qrexec_timeout=$qto"
  qvm-check -q "$v" 2>/dev/null && { qvm-kill "$v" 2>/dev/null || true; qvm-remove -f "$v"; }
  qvm-create -q -C AppVM -t "$TPL" -l red --prop netvm= --prop kernel="$kern" \
    --prop memory=500 --prop maxmem=900 --prop vcpus=2 --prop qrexec_timeout="$qto" "$v"
  qvm-tags "$v" add rv3v49

  s=$(date +%s)
  timeout $((qto + 40)) qvm-start "$v"
  rc=$?
  echo "qvm-start exit=$rc after $(($(date +%s) - s)) s"
  if [ "$rc" != 0 ]; then
    echo "qube state: $(qvm-ls --raw-data --fields state "$v")"
    echo "-- console lines about privcmd, libvchan and the qubes services:"
    grep -aE 'xen_evtchn|xen_privcmd|xc_evtchn_status|EVTCHNOP_status|Operation not permitted|qubes-sysinit|qubes-db|qubes-qrexec' \
      "/var/log/xen/console/guest-$v.log" 2>/dev/null | tail -25 || true
    qvm-kill "$v" 2>/dev/null || true
    qvm-remove -f "$v" 2>/dev/null || true
    continue
  fi

  timeout 90 qvm-run -q -u root --pass-io "$v" 'bash -s' <<'EOF'
echo "guest kernel=$(uname -r) cmdline_privcmd=$(grep -o "xen_privcmd[^ ]*" /proc/cmdline || echo restricted)"
echo "xen_evtchn: $(modinfo -F filename xen_evtchn) sha256=$(sha256sum $(modinfo -F filename xen_evtchn) | cut -c1-16) taint=$(cat /sys/module/xen_evtchn/taint)"
echo "libvchan: $(rpm -q qubes-libvchan-xen) sha256=$(sha256sum /usr/lib64/libvchan-xen.so.1 | cut -c1-16)"
echo "qubesdb-read /name: $(qubesdb-read /name)"
echo "gui-agent: $(systemctl is-active qubes-gui-agent)"
for p in qrexec-agent qubesdb-daemon qubes-gui; do
  pid=$(pgrep -o -x "$p")
  [ -n "$pid" ] || continue
  xen_fds=$(ls -l /proc/$pid/fd 2>/dev/null | grep -o "/dev/xen/[a-z]*" | sort | uniq -c | tr -s " " | tr "\n" ",")
  echo "$p pid $pid: /dev/xen fds: ${xen_fds:-none}"
done
EOF

  echo "-- GUI window from $v"
  qvm-run -q "$v" "xterm -T RV3V49-VMGUI-$tag -e sleep 20" </dev/null >/dev/null 2>&1 &
  sleep 8
  wins=$(su - user -c 'DISPLAY=:0 timeout 10 wmctrl -l' 2>/dev/null | grep "RV3V49-VMGUI-$tag")
  echo "dom0 window for $v: ${wins:-none}"

  echo "-- waiting-state check (vchan-wait-test): fds at t=2s, peer killed at t=4s"
  ensure_peer
  peer_domid=$(qvm-prefs rv3v49-peer xid)
  qvm-run -q --pass-io "$v" 'bash -s' <<EOF &
timeout 25 /usr/bin/vchan-wait-test $peer_domid 4949 > /tmp/vwt.out 2>&1 &
wpid=\$!
sleep 2
cpid=\$(pgrep -P \$wpid -x vchan-wait-test || echo \$wpid)
echo "vchan-wait-test t=2s /dev/xen fds: \$(ls -l /proc/\$cpid/fd 2>/dev/null | grep -o '/dev/xen/[a-z]*' | sort | uniq -c | tr -s ' ' | tr '\n' ',')"
sleep 12
kill -0 \$cpid 2>/dev/null && echo "vchan-wait-test t=14s /dev/xen fds: \$(ls -l /proc/\$cpid/fd 2>/dev/null | grep -o '/dev/xen/[a-z]*' | sort | uniq -c | tr -s ' ' | tr '\n' ',')"
wait \$wpid
echo "vchan-wait-test exit=\$? (124=still waiting at 25 s)"
sed 's/^/  vwt: /' /tmp/vwt.out
EOF
  vw_job=$!
  sleep 4
  qvm-kill rv3v49-peer >/dev/null 2>&1
  echo "peer killed for the waiting-state check at $(date -u +%T)"
  wait "$vw_job"

  echo "-- connected peer-death check: $v -> rv3v49-peer test.V49Hold, peer killed after 6 s"
  ensure_peer
  qvm-run -q --pass-io "$v" 'bash -s' <<'EOF' &
s=$(date +%s)
timeout 60 qrexec-client-vm rv3v49-peer test.V49Hold </dev/null >/tmp/hold.out 2>&1
rc=$?
echo "caller exit=$rc after $(($(date +%s) - s)) s (124 = still waiting at 60 s)"
sed "s/^/  out: /" /tmp/hold.out
EOF
  hold_job=$!
  sleep 6
  qvm-kill rv3v49-peer >/dev/null 2>&1
  echo "peer killed at $(date -u +%T)"
  wait "$hold_job"

  echo "-- normal use: 3 MB each way between $v and rv3v49-peer, qvm-copy, dom0 calls"
  ensure_peer
  qvm-run -q --pass-io "$v" 'head -c 3000000 /dev/zero | timeout 60 qrexec-client-vm rv3v49-peer test.V49Count; echo "fwd_3MB exit=$?"'
  qvm-run -q -u root --pass-io "$v" 'mkdir -p /usr/local/etc/qubes-rpc; printf "#!/bin/sh\nwc -c\n" > /usr/local/etc/qubes-rpc/test.V49Count; chmod +x /usr/local/etc/qubes-rpc/test.V49Count'
  qvm-run -q --pass-io rv3v49-peer "head -c 3000000 /dev/zero | timeout 60 qrexec-client-vm $v test.V49Count; echo rev_3MB exit=\$?"
  qvm-run -q --pass-io "$v" 'head -c 4000000 /dev/urandom > /tmp/c.bin && sha256sum /tmp/c.bin | cut -c1-16 && timeout 60 qvm-copy-to-vm rv3v49-peer /tmp/c.bin && echo "qvm-copy exit=0"'
  qvm-run -q --pass-io rv3v49-peer "sha256sum /home/user/QubesIncoming/$v/c.bin | cut -c1-16"
  echo "dom0 -> qube calls: $(for i in 1 2 3 4 5; do timeout 30 qvm-run -q --pass-io "$v" true && echo -n "ok "; done)"

  s=$(date +%s)
  qvm-shutdown --wait --timeout 90 "$v"
  echo "shutdown exit=$? after $(($(date +%s) - s)) s"
  qvm-remove -f "$v"
done
qvm-shutdown --wait --timeout 90 rv3v49-peer 2>/dev/null || qvm-kill rv3v49-peer 2>/dev/null || true
echo "== VM arm=$ARM done $(date -u +%FT%TZ)"
