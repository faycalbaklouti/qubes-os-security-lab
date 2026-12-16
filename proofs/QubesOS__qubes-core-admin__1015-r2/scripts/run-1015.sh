set -u
T=10.0.2.2
D=test-dvm
echo "== $(date -u +%FT%TZ) arm: $ARM; installed $(rpm -q qubes-core-dom0); dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
(cd /usr/lib/python3.13/site-packages/qubes && sha256sum vm/dispvm.py vm/mix/dvmtemplate.py)
t0=$(date '+%Y-%m-%d %H:%M:%S')
mkdir -p /root/prtest/run

preloads() { qvm-features $D preload-dispvm 2>/dev/null; }
disposables() { qvm-ls --raw-data --fields name,state 2>/dev/null | grep -E '^disp[0-9]+\|' | tr '\n' ' '; }
rules() { qvm-firewall --raw "$1" list 2>&1 | tr '\n' ' '; }
show() {
  p=$(preloads)
  if [ -z "$p" ]; then echo "    preloaded disposables of $D: none"; return; fi
  for d in $p; do
    echo "    preloaded: $d state=$(qvm-ls --raw-data --fields state "$d" 2>&1) ready=$(qvm-features "$d" preload-dispvm-completed 2>/dev/null) rules: $(rules "$d")"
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
wait_starting() {
  for i in $(seq 1 120); do
    [ -n "$(preloads)" ] && return 0
    sleep 1
  done
  echo "    NO PRELOADED DISPOSABLE STARTED WITHIN 120 s"; return 1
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
journal() {
  n=$(journalctl -u qubesd --since "$1" --no-pager -o cat | grep -cE 'ERROR|Traceback|never retrieved')
  echo "    qubesd journal since $1: $n lines with ERROR, Traceback or 'never retrieved'"
  journalctl -u qubesd --since "$1" --no-pager -o cat | grep -E 'ERROR|never retrieved|^[A-Za-z.]*(Error|Exception):' | cut -c1-250 | head -8 | sed 's/^/      | /'
}
fwchange() {
  if qvm-firewall --raw $D list | head -1 | grep -q '^action=drop'; then
    qvm-firewall $D del --rule-no 0; echo "    \$ qvm-firewall $D del --rule-no 0    ($D rules now: $(rules $D))"
  else
    qvm-firewall $D add --before 0 drop; echo "    \$ qvm-firewall $D add --before 0 drop    ($D rules now: $(rules $D))"
  fi
}
propchange() {
  if [ "$(qvm-prefs $D vcpus)" = 1 ]; then v=2; else v=1; fi
  qvm-prefs $D vcpus $v; echo "    \$ qvm-prefs $D vcpus $v"
}

echo "--- start: no preloaded disposables, default firewall, then preload-dispvm-max=1 on $D"
qvm-features $D preload-dispvm-max 0; wait_none
qvm-firewall $D reset; qvm-prefs $D vcpus 2
echo "    $D rules: $(rules $D) vcpus (set explicitly, so that disposables copy it): $(qvm-prefs $D vcpus)"
qvm-features $D preload-dispvm-max 1
wait_ready; show

echo "--- 1. nothing changed: the request gets the preloaded disposable (must keep working)"
request
echo "--- 2. the list refills after use (must keep working)"
wait_ready; show

echo "--- 3. a drop rule is put first in the firewall of $D; 5 s later a disposable is requested"
p=$(preloads)
t3=$(date '+%Y-%m-%d %H:%M:%S')
fwchange
sleep 5; show
for d in $p; do
  ip=$(qvm-prefs "$d" ip 2>/dev/null)
  if [ -n "$ip" ]; then
    echo "    $d ($ip) in the QubesDB of sys-firewall: $(qvm-run --pass-io --no-gui -u root sys-firewall "qubesdb-multiread /qubes-firewall/$ip/" </dev/null 2>&1 | tr '\n' ' ')"
  else
    echo "    $d no longer exists"
  fi
done
request
discards "$t3"

echo "--- 4. the next preloaded disposable was created after the change"
wait_ready; show
request

echo "--- 5. a property of $D changes (vcpus): the preloaded disposable is replaced (existing behaviour, must keep working)"
wait_ready; show
propchange
sleep 5; show
sleep 30; wait_ready; show

if [ "${LIFECYCLE:-0}" = 1 ]; then
  lifecycle() {
    label=$1; pending=$2
    echo "--- $label"
    qvm-features $D preload-dispvm-max 0; wait_none
    qvm-features $D preload-dispvm-max 1; wait_starting; sleep 6
    tl=$(date '+%Y-%m-%d %H:%M:%S'); show
    if [ "$pending" = 1 ]; then
      ts=$(date +%s)
      ( request > /root/prtest/run/request.out 2>&1 ) &
      rp=$!
      sleep 6
      echo "    a request is waiting; disposables now: $(disposables)"; show
    fi
    fwchange
    sleep 8
    echo "    8 s later, disposables: $(disposables)"; show
    if [ "$pending" = 1 ]; then
      wait $rp; cat /root/prtest/run/request.out
      echo "    (the request returned after $(( $(date +%s) - ts )) s)"
    fi
    journal "$tl"
    wait_ready; show
    request
    discards "$tl"
  }
  lifecycle "L1. the firewall of $D changes while a preloaded disposable is still starting; a disposable is requested once it is ready" 0
  lifecycle "L2. the firewall of $D changes while a request waits for a preloaded disposable that is still starting; then one more request" 1
fi

echo "--- 6. no preloaded disposables: a firewall change on $D, then a normal disposable (must keep working)"
qvm-features $D preload-dispvm-max 0; wait_none
qvm-firewall $D reset
t6=$(date '+%Y-%m-%d %H:%M:%S')
fwchange
journal "$t6"
request
fwchange
request

echo "--- 7. the firewall of an ordinary qube (must keep working)"
qvm-start test-app; echo "    qvm-start test-app rc=$?"
pingapp() { echo "    test-app rules: $(rules test-app)-> $(qvm-run --pass-io --no-gui test-app "ping -c 3 -W 2 $T | grep 'packets transmitted'" </dev/null 2>&1)"; }
pingapp
qvm-firewall test-app add --before 0 drop; sleep 5; pingapp
qvm-firewall test-app reset; sleep 5; pingapp
qvm-shutdown --wait --timeout 120 test-app; echo "    qvm-shutdown test-app rc=$?"

echo "--- end"
qvm-firewall $D reset; qvm-prefs --default $D vcpus
echo "    disposables left: [$(disposables)] preloaded: [$(preloads)]"
j=$(journalctl -u qubesd --since "$t0" --no-pager -o cat)
echo "qubesd journal since $t0: $(echo "$j" | grep -c 'never retrieved') 'never retrieved' lines, $(echo "$j" | grep -ci 'unhandled exception') 'unhandled exception' lines"
