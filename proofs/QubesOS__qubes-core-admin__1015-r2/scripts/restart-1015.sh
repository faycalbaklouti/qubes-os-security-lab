set -u
T=10.0.2.2
D=test-dvm
echo "== $(date -u +%FT%TZ) qubesd restart with a waiting preloaded disposable, $ARM; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
(cd /usr/lib/python3.13/site-packages/qubes && sha256sum vm/dispvm.py)
mkdir -p /root/prtest/run

preloads() { qvm-features $D preload-dispvm 2>/dev/null; }
disposables() { qvm-ls --raw-data --fields name,state 2>/dev/null | grep -E '^disp[0-9]+\|' | tr '\n' ' '; }
rules() { qvm-firewall --raw "$1" list 2>&1 | tr '\n' ' '; }
show() {
  p=$(preloads)
  if [ -z "$p" ]; then echo "    preloaded disposables of $D: none"; return; fi
  for d in $p; do
    echo "    preloaded: $d state=$(qvm-ls --raw-data --fields state "$d" 2>&1) ready=$(qvm-features "$d" preload-dispvm-completed 2>/dev/null) rules as qubesd has them: $(rules "$d")"
  done
}
wait_ready() {
  for i in $(seq 1 150); do
    for d in $(preloads); do
      if [ "$(qvm-features "$d" preload-dispvm-completed 2>/dev/null)" = 1 ]; then
        echo "    (a preloaded disposable is ready after $(( (i - 1) * 4 )) s)"; return 0
      fi
    done
    sleep 4
  done
  echo "    NO PRELOADED DISPOSABLE IS READY AFTER 600 s"; return 1
}
wait_none() {
  for i in $(seq 1 100); do
    [ -z "$(preloads)" ] && [ -z "$(disposables)" ] && return 0
    sleep 3
  done
  echo "    DISPOSABLES STILL THERE: $(disposables)"; return 1
}
request() {
  out=$(timeout 1500 qvm-run --pass-io --no-gui --dispvm=$D "echo ran-in-\$(qubesdb-read /name); ping -c 3 -W 2 $T | grep 'packets transmitted'" </dev/null 2>&1 | tr '\n' ' ')
  echo "    \$ qvm-run --dispvm=$D 'ping -c 3 -W 2 $T' -> $out"
}
discards() {
  journalctl -u qubesd --since "$1" --no-pager -o cat | grep -E 'Discarding preloaded disposable|falling back to normal' | cut -c1-200 | sed 's/^/      qubesd: /'
}
netqube() {
  ip=$(qvm-prefs "$1" ip 2>/dev/null)
  echo "    $1 ($ip) in the QubesDB of sys-firewall: $(qvm-run --pass-io --no-gui -u root sys-firewall "qubesdb-multiread /qubes-firewall/$ip/" </dev/null 2>&1 | tr '\n' ' ')"
}

echo "--- start: no preloaded disposables; a drop rule first in the firewall of $D; then preload-dispvm-max=1"
qvm-features $D preload-dispvm-max 0; wait_none
qvm-firewall $D reset; qvm-firewall $D add --before 0 drop; qvm-prefs $D vcpus 2
echo "    $D rules: $(rules $D)"
qvm-features $D preload-dispvm-max 1
wait_ready; show
p=$(preloads)
for d in $p; do netqube "$d"; done

echo "--- R1. qubesd restarts while the preloaded disposable waits; then a disposable is requested"
tr=$(date '+%Y-%m-%d %H:%M:%S')
systemctl restart qubesd
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
echo "    \$ systemctl restart qubesd    (answers again after ${i} s); $D rules: $(rules $D)"
show
for d in $p; do netqube "$d"; done
request
discards "$tr"

echo "--- R2. the next preloaded disposable"
wait_ready; show
request

echo "--- end"
qvm-features $D preload-dispvm-max 0; wait_none
qvm-firewall $D reset
echo "    disposables left: [$(disposables)] preloaded: [$(preloads)]; $D rules: $(rules $D)"
echo "qubesd journal since $tr: $(journalctl -u qubesd --since "$tr" --no-pager -o cat | grep -ci 'unhandled exception') 'unhandled exception' lines"
