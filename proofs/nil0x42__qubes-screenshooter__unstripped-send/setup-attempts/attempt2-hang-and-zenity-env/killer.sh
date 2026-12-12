# kills the qvm-run that the screenshooter script leaves waiting on the qube xclip daemon
while pgrep -f "bash ss-run.sh" >/dev/null; do
  for p in $(pgrep -f "^/usr/bin/python3 /usr/bin/qvm-run -q -- e2e-k1a-shot printf"); do
    age=$(ps -o etimes= -p $p | tr -d " "); [ "${age:-0}" -ge 15 ] && { echo "$(date -u +%T) killed waiting qvm-run $p (age $age s)" >> /root/e2e/K1a/ss/killer.log; kill $p; }
  done
  sleep 2
done
