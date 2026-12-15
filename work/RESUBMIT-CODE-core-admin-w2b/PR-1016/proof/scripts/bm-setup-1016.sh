set -u
C=test-clock; Q=test-call; D=/root/e2e/test; LANE=<lane>
vm() { q=$1; shift; timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d "$q" "$1" </dev/null 2>&1; }
put() { timeout 100 /usr/lib/qubes/qrexec-client -w 60 -d "$1" "$2"; }
echo "== $(date -u +%FT%TZ) set-up for the burst check on $(hostname) (boot_id $(cat /proc/sys/kernel/random/boot_id)); installed $(rpm -q qubes-core-dom0); clockvm now [$(qubes-prefs clockvm)]"
mkdir -p $D
for q in $C $Q; do
  qvm-check -q $q 2>/dev/null && { echo "$q exists already"; continue; }
  qvm-create --class AppVM --template fedora-44-xfce --label yellow $q; echo "qvm-create $q rc=$?"
  qvm-prefs $q netvm ''; qvm-prefs $q maxmem 0; qvm-prefs $q memory 800
done
for q in $C $Q; do qvm-start $q; echo "qvm-start $q rc=$?"; done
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
echo "--- /home/user/call.sh in $Q (N calls at once; a line feed in the answer is shown as \$)"
vm $Q 'user:cat /home/user/call.sh'
echo "clock qube's own qubes.GetDate (no wrapper; it answers normally): $(vm $C 'user:ls /usr/local/etc/qubes-rpc/ 2>/dev/null | wc -l') files in /usr/local/etc/qubes-rpc"
echo "running: $(qvm-ls --raw-data --fields name,state | grep -E '^test-c' | tr '\n' ' ')"
