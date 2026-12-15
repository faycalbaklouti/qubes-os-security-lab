#!/bin/bash
P=$1
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/features-$P.log) 2>&1
A=$OK
PFX=supported-rpc.w2c-
elapsed() { echo "$(date +%s.%N) - $1" | bc | sed 's/^\./0./; s/\(\.[0-9][0-9]\).*/\1/'; }
stored() { qvm-features $A 2>/dev/null | grep -c "^$PFX"; }
xml() { stat -c %s /var/lib/qubes/qubes.xml; }
fill() {
  timeout 900 qvm-run -p -u user $A "python3 - $1" <<'PY'
import sys, qubesdb
q = qubesdb.QubesDB()
q.rm("/features-request/")
for i in range(int(sys.argv[1])):
    q.write("/features-request/supported-rpc.w2c-%d" % i, "1")
print("entries under /features-request/ in the qube's QubesDB: %d" % len(q.list("/features-request/")))
PY
}
call() { timeout 600 qvm-run -p -u user $A 'qrexec-client-vm dom0 qubes.FeaturesRequest </dev/null'; }
reset() {
  fill 1 >/dev/null 2>&1; call >/dev/null 2>&1
  quiet qvm-features --unset $A ${PFX}0
  quiet qvm-run -p -u user $A 'qubesdb-rm /features-request/'
  echo "[reset: test features stored for the qube: $(stored); qubes.xml: $(xml) bytes]"
}
flood() {
  local n=$1
  echo; echo "===== $2 a request with $n entries"
  echo "[before: test features stored for the qube: $(stored); qubes.xml: $(xml) bytes]"
  echo "[$A]\$ write $n entries named ${PFX}N with value 1 under /features-request/ in the qube's own QubesDB (as user)"
  local s=$(date +%s.%N)
  fill $n
  echo "[exit $? after $(elapsed $s) s]"
  local S=$(date '+%F %T')
  ( while :; do t=$(date +%s%3N); timeout 300 qvm-ls --raw-list >/dev/null 2>&1; rc=$?; echo "$(( $(date +%s%3N) - t )) $rc"; sleep 0.2; done ) > $D/logs/features-$P-sampler.tmp 2>/dev/null &
  local sampler=$!
  sleep 2
  echo "[$A]\$ qrexec-client-vm dom0 qubes.FeaturesRequest"
  s=$(date +%s.%N)
  call
  echo "[exit $? after $(elapsed $s) s]"
  sleep 2
  kill $sampler 2>/dev/null; wait $sampler 2>/dev/null
  sort -n $D/logs/features-$P-sampler.tmp | awk '{a[NR]=$1; if ($2 != 0) bad++} END {printf "[qvm-ls --raw-list in dom0 during the request: %d calls, median %d ms, slowest %d ms, failed %d]\n", NR, a[int((NR+1)/2)], a[NR], bad+0}'
  rm -f $D/logs/features-$P-sampler.tmp
  echo "[after: test features stored for the qube: $(stored); qubes.xml: $(xml) bytes]"
  echo "\$ journalctl -u qubesd --since '$S' | grep FeaturesRequest"
  journalctl -u qubesd --since "$S" --no-pager -o short-iso | grep -E "FeaturesRequest|Too many" | tail -3
  reset
}

echo "===== qubes.FeaturesRequest scenarios, package under test: $P"
hdr
r sha256sum /usr/lib/python3.13/site-packages/qubes/api/misc.py
r grep -n FeaturesRequest /etc/qubes/policy.d/90-default.policy
ensure $A
reset

echo; echo "===== F1. the request of the qube's own post-install scripts, with every service of the template announced"
echo "[$A]# run the feature scripts of /etc/qubes/post-install.d, then qvm-features-request --commit"
timeout 300 qvm-run -p -u root $A 'qubesdb-rm /features-request/; cd /etc/qubes/post-install.d && ./10-qubes-core-agent-features.sh && ./10-qubes-core-agent-memory-hotplug.sh && sed "s/^persistence=.*/persistence=full/" 10-qubes-core-agent-rpc.sh | bash && ./20-qubes-guivm-gui-agent.sh && ./20-qubes-pipewire.sh; echo "entries under /features-request/: $(qubesdb-list /features-request/ | wc -l), supported-rpc among them: $(qubesdb-list /features-request/ | grep -c "^supported-rpc\.")"; qvm-features-request --commit; echo "[qvm-features-request --commit: exit $?]"'
echo "[exit $?]"
echo "[supported-rpc features stored for the qube: $(qvm-features $A | grep -c '^supported-rpc\.'); all features of the qube: $(qvm-features $A | wc -l)]"
reset

i=2; for n in ${SIZES:-1024 1025 20000}; do flood $n F$i.; i=$((i+1)); done

echo; echo "[end of run $P: $(state $A); features of the qube: $(qvm-features $A | wc -l); qubes.xml: $(xml) bytes]"
echo FEATURES-DONE-$P
