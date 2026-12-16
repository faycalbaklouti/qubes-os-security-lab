set -u
C=test-clock; Q=test-call1
vm() { q=$1; shift; timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d "$q" "$1" </dev/null 2>&1; }
put() { timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d "$1" "$2"; }
echo "== $(date -u +%FT%TZ) setup for the clockvm test; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "clockvm before the test: [$(qubes-prefs clockvm)]"
echo "dom0 limit of grant pages for vchan servers: $(cat /sys/module/xen_gntalloc/parameters/limit)"
for q in sys-usb sys-firewall sys-net; do [ "$(qvm-ls --raw-data --fields state $q)" = Running ] && qvm-pause $q; done
echo "(the test system is a small nested one: its service qubes are paused during this test, which needs no network)"
echo "service qubes: $(qvm-ls --raw-data --fields name,state | grep -E '^sys-(usb|firewall|net)\|' | tr '\n' ' ')"
for q in $C $Q; do
  qvm-create --class AppVM --template fedora-44-xfce --label yellow $q; echo "qvm-create $q rc=$?"
  qvm-prefs $q netvm ''; qvm-prefs $q maxmem 0; qvm-prefs $q memory 800
done
echo "(the two qubes have no net qube and a fixed 800 MB, so that memory balancing stays out of the test)"
for q in $C $Q; do
  qvm-start $q; echo "qvm-start $q rc=$?"
  vm $q 'root:loginctl enable-linger user; mkdir -p /home/user/.config/systemd/user; ln -sf /dev/null /home/user/.config/systemd/user/qubes-notification-agent.service; chown -R user:user /home/user/.config' > /dev/null
done
echo "(dom0 of the test system has no user session, so the notification agent of a qube can't reach dom0 and restarts"
echo " in a loop; it is masked in the two qubes, and their user manager is kept running, as in a qube with a session)"
put $C 'root:mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/qubes.GetDate && chmod +x /usr/local/etc/qubes-rpc/qubes.GetDate && echo normal > /home/user/clock-mode' <<'EOF'
#!/bin/sh
case "$(cat /home/user/clock-mode)" in
  silent) exec sleep 100000 ;;
  stall) date -u -Ins -d '+120 seconds'; exec sleep 100000 ;;
  flood) date -u -Ins -d '+120 seconds'; exec head -c 200000 /dev/zero ;;
  *) exec /etc/qubes-rpc/qubes.GetDate "$@" ;;
esac
EOF
echo "--- /usr/local/etc/qubes-rpc/qubes.GetDate in $C (the mode is read from /home/user/clock-mode)"
vm $C 'user:cat /usr/local/etc/qubes-rpc/qubes.GetDate'
put $C 'user:cat > /home/user/normal-in.sh; chmod +x /home/user/normal-in.sh' <<'EOF'
#!/bin/sh
python3 -c "import time; time.sleep($1)"
echo normal > /home/user/clock-mode
EOF
echo "--- /home/user/normal-in.sh in $C (back to normal mode after N seconds, without a new call from dom0)"
vm $C 'user:cat /home/user/normal-in.sh'
put $Q 'user:cat > /home/user/call.sh; chmod +x /home/user/call.sh' <<'EOF'
#!/bin/bash
n=$1; arg=${2:-}
for i in $(seq "$n"); do
  (
    s=$(date +%s%N)
    out=$(timeout 90 qrexec-client-vm @default "qubes.GetDate$arg" 2>/dev/null | head -c 64 | tr '\n' '$'; echo " rc=${PIPESTATUS[0]}")
    echo "$(( ($(date +%s%N) - s) / 1000000 )) ms: $out"
  ) &
done
wait
EOF
put $Q 'user:cat > /home/user/two-batches.sh; chmod +x /home/user/two-batches.sh' <<'EOF'
#!/bin/bash
n1=$1; pause=$2; n2=$3
one() {
  s=$(date +%s%N)
  out=$(timeout 90 qrexec-client-vm @default qubes.GetDate+nanoseconds 2>/dev/null | head -c 64 | tr '\n' '$'; echo " rc=${PIPESTATUS[0]}")
  echo "$1 $(( ($(date +%s%N) - s) / 1000000 )) ms: $out"
}
for i in $(seq "$n1"); do one first & done
sleep "$pause"
for i in $(seq "$n2"); do one later & done
wait
EOF
echo "--- /home/user/call.sh in $Q (N calls at once; a line feed in the answer is shown as \$)"
vm $Q 'user:cat /home/user/call.sh'
echo "--- /home/user/two-batches.sh in $Q (N1 calls at once, and N2 more after a pause)"
vm $Q 'user:cat /home/user/two-batches.sh'
qubes-prefs clockvm $C
echo "clockvm for the test: [$(qubes-prefs clockvm)]; policy: $(grep -h 'qubes.GetDate' /etc/qubes/policy.d/*.policy | tr -s ' ' | tr '\n' ';')"
echo "running: $(qvm-ls --raw-data --fields name,state | grep -E '^test-c' | tr '\n' ' '); user manager in $C: $(vm $C 'user:loginctl show-user user -p Linger -p State' | tr '\n' ' ')"
