#!/bin/bash
# End-to-end runs for the 15 Dec revisions of QubesOS/qubes-core-qrexec#256, #261 and #262 on the standing lab dom0.
# A qrexec-daemon keeps the binary it was started with, so each dom0 swap lasts only while that revision's qubes
# start (#256, #261) or while its calls run (#262, a script run per call); stock is restored after each window.
set -u
D=/root/e2e/rcqw2; LOG=$D/logs; mkdir -p $LOG
LANE=RESUBMIT-CODE-core-qrexec-w2
BOOT=$(cat /proc/sys/kernel/random/boot_id)
P=e2e-rcqw2
exec > >(tee -a $LOG/run-dom0.log) 2>&1
note() { echo "$(date -u +%FT%TZ) $LANE $* (boot_id $BOOT)" >> /root/e2e/SWAP.log; }
LONG=$(head -c 4500 /dev/zero | tr '\0' A)
CMD5K=$(head -c 5000 /dev/zero | tr '\0' A)
PKGS="qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0"

dpid() { pgrep -o -f -- "qrexec-daemon .*-- [0-9]+ $1 user"; }
dstate() { local p; p=$(dpid "$1"); if [ -n "$p" ]; then echo "$1: daemon pid $p exe $(sha256sum /proc/$p/exe | cut -c1-16)"; else echo "$1: daemon GONE"; fi; }
dlog() { echo "  $1 daemon log: $(tail -n "${2:-2}" /var/log/qubes/qrexec.$1.log 2>/dev/null | cut -c1-220 | tr '\n' '|')"; }
mkq() { qvm-check -q "$1" 2>/dev/null && { qvm-kill "$1" 2>/dev/null; qvm-remove -f "$1"; }; qvm-create -q -C AppVM -t "$2" -l red --prop netvm= --prop qrexec_timeout=600 "$1" && qvm-tags "$1" add e2e-rcqw2; }
startall() {
  local q p pids=()
  for q in "$@"; do qvm-start -q "$q" & pids+=($!); done
  for p in "${pids[@]}"; do wait "$p"; done
  for q in "$@"; do if timeout 240 qvm-run -q --pass-io "$q" true; then echo "started $(dstate "$q")"; else echo "QUBE $q DID NOT START"; FAILED=1; fi; done
}
startq() { qvm-start -q "$1" && timeout 240 qvm-run -q --pass-io "$1" true && echo "started $(dstate "$1")" && return 0; echo "QUBE $1 DID NOT START"; FAILED=1; return 1; }
FAILED=0
abort_if_failed() { [ "$FAILED" = 0 ] && return; echo "== stopping: a qube did not start"; cleanup; exit 1; }
svc() { printf '%s\n' "$3" | qvm-run -q -u root --pass-io "$1" "mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/$2 && chmod +x /usr/local/etc/qubes-rpc/$2"; }
inq() { local out rc; out=$(timeout "${3:-90}" qvm-run -q -u "${4:-user}" --pass-io "$1" "$2" 2>&1); rc=$?; printf '%s\n' "$out" | sed 's/^/  /'; echo "  [qvm-run in $1 exit $rc]"; }
ref() { rpm2cpio "$1" | cpio -i --quiet --to-stdout ./usr/sbin/qrexec-daemon | sha256sum | cut -c1-16; }
swap() { rpm -Uvh --oldpackage --noscripts --notriggers "$2"/qubes-core-qrexec-4*.rpm "$2"/qubes-core-qrexec-libs-4*.rpm "$2"/qubes-core-qrexec-dom0-4*.rpm > /dev/null && note "SWAP $1: $(rpm -q qubes-core-qrexec-dom0)"; echo "== $(date -u +%T) swapped: $(rpm -q $PKGS | tr '\n' ' ')"; }
restore() {
  rpm -Uvh --oldpackage --noscripts --notriggers $D/rpms/stock/qubes-core-qrexec-4*.rpm $D/rpms/stock/qubes-core-qrexec-libs-4*.rpm $D/rpms/stock/qubes-core-qrexec-dom0-4*.rpm > /dev/null
  local v; v=$(rpm -V $PKGS | tr '\n' ';')
  note "SWAP END restored: $(rpm -q $PKGS | tr '\n' ' ') rpm-V=${v:-clean}"
  echo "== $(date -u +%T) restored stock: $(rpm -q $PKGS | tr '\n' ' ') rpm -V: ${v:-clean}"
}
lock() { exec 9> /root/e2e/LOCK; flock -w 3600 9 || { echo "LOCK not free after 1 h, stopping"; cleanup; exit 1; }; note "SWAP START: $1"; }
unlock() { flock -u 9; exec 9>&-; }
ns_test() {
  local d; d=$(mktemp -d $D/ns.XXXX); mkdir -p "$d/etc" "$d/run"
  cp -a /etc/qubes/policy.d/. "$d/etc/"; [ -d /run/qubes/policy.d ] && cp -a /run/qubes/policy.d/. "$d/run/"
  echo "-- $1: policy.RegisterArgument $(sha256sum /etc/qubes-rpc/policy.RegisterArgument | cut -c1-16), service name rcqw2.Svc+bad, run directly in a private mount namespace on copies of /etc/qubes/policy.d and /run/qubes/policy.d"
  unshare -m sh -c "mount --bind $d/etc /etc/qubes/policy.d && { [ ! -d /run/qubes/policy.d ] || mount --bind $d/run /run/qubes/policy.d; } && printf KEY1 | QREXEC_REMOTE_DOMAIN=$P-b QREXEC_REQUESTED_TARGET=$P-f QREXEC_SERVICE_ARGUMENT=rcqw2.Svc+bad python3 /etc/qubes-rpc/policy.RegisterArgument; echo \"  script exit=\$?\"; echo \"  60-registered-arguments.policy: \$(cat /etc/qubes/policy.d/60-registered-arguments.policy 2>&1)\"; python3 -c 'from qrexec.policy.parser import FilePolicy; FilePolicy(); print(\"policy loads\")' 2>&1 | tail -n 1 | sed 's/^/  load: /'"
  rm -rf "$d"
}
cleanup() {
  for v in $(qvm-ls --raw-list | grep "^$P-"); do qvm-kill "$v" > /dev/null 2>&1; done
  for v in $(qvm-ls --raw-list | grep "^$P-" | grep -vE "^$P-(gui|t261)$"); do qvm-remove -f "$v"; done
  for v in $P-gui $P-t261; do qvm-check -q $v 2>/dev/null && qvm-remove -f $v; done
  rm -f /etc/qubes/policy.d/30-$P.policy /etc/qubes/policy.d/60-registered-arguments.policy
  [ -e $D/60-registered-arguments.policy.saved ] && cp -a $D/60-registered-arguments.policy.saved /etc/qubes/policy.d/60-registered-arguments.policy && rm -f $D/60-registered-arguments.policy.saved
  rm -rf $D/ns.*
  echo "== cleanup: qubes left: $(qvm-ls --raw-list | grep -c "^$P-"); policy.d: $(ls /etc/qubes/policy.d | tr '\n' ' ')"
  echo "== rpm -V $PKGS: $(rpm -V $PKGS | tr '\n' ';')"
  note "NOTE END: $P-* qubes left: $(qvm-ls --raw-list | grep -c "^$P-"); 30-$P.policy and 60-registered-arguments.policy removed; $(rpm -q qubes-core-qrexec-dom0)"
}

on_exit() { rpm -q qubes-core-qrexec-dom0 | grep -q rcw2pr && { echo "== exit with a test build installed: restoring"; exec 9> /root/e2e/LOCK; flock -w 600 9; restore; flock -u 9; }; }
trap on_exit EXIT
trap 'exit 1' TERM INT
[ -e /etc/qubes/policy.d/60-registered-arguments.policy ] && cp -a /etc/qubes/policy.d/60-registered-arguments.policy $D/60-registered-arguments.policy.saved
echo "== $(date -u +%FT%TZ) $(hostname) dom0 $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') boot_id $BOOT"
rpm -q $PKGS
echo "rpm -V before: '$(rpm -V $PKGS | tr '\n' ';')'"
for r in $D/rpms/stock/*.rpm; do echo "stock rpm: $(rpm -K "$r" | sed 's#.*/##')"; done
echo "qrexec-daemon sha256 (first 16): installed $(sha256sum /usr/sbin/qrexec-daemon | cut -c1-16), stock rpm $(ref $D/rpms/stock/qubes-core-qrexec-dom0-4*.rpm), #256 $(ref $D/rpms/256/qubes-core-qrexec-dom0-4*.rpm), #261 $(ref $D/rpms/261/qubes-core-qrexec-dom0-4*.rpm), #262 $(ref $D/rpms/262/qubes-core-qrexec-dom0-4*.rpm)"
echo "policy.RegisterArgument sha256 (first 16): installed $(sha256sum /etc/qubes-rpc/policy.RegisterArgument | cut -c1-16)"
note "NOTE START: throwaway qubes $P-* (AppVMs of fedora-44-xfce and of its clone $P-t261 with the #261 revision's qube packages), /etc/qubes/policy.d/30-$P.policy; dom0 qubes-core-qrexec swaps for the qubes-core-qrexec#256, #261 and #262 revisions, each only while its qubes start or its calls run, stock restored after each"
cat > /etc/qubes/policy.d/30-$P.policy <<'EOF'
rcqw2.Ask * @tag:e2e-rcqw2 @tag:e2e-rcqw2 ask
rcqw2.Echo * @tag:e2e-rcqw2 @tag:e2e-rcqw2 allow
rcqw2.Denied * @tag:e2e-rcqw2 @anyvm deny notify=no
policy.RegisterArgument * e2e-rcqw2-b @tag:e2e-rcqw2 allow target=dom0
EOF

echo; echo "== setup: template clone $P-t261 with the #261 qube packages"
qvm-check -q $P-t261 2>/dev/null && qvm-remove -f $P-t261
qvm-clone -q fedora-44-xfce $P-t261 && qvm-prefs -q $P-t261 qrexec_timeout 600 && qvm-start -q $P-t261
for r in $D/rpms/261vm/*.rpm; do qvm-run -q -u root --pass-io $P-t261 "cat > /tmp/$(basename "$r")" < "$r"; done
inq $P-t261 'rpm -Uvh /tmp/qubes-core-qrexec*.rpm 2>&1 | tail -n 2; rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm qubes-core-qrexec-vm-selinux; rpm -V qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-vm && echo "rpm -V clean"' 300 root
qvm-shutdown -q --wait $P-t261
for q in gui b f s256 s261a s261e; do mkq $P-$q fedora-44-xfce; done
mkq $P-p261d $P-t261
qvm-prefs $P-s256 guivm $P-gui
startall $P-gui $P-b; abort_if_failed; svc $P-gui policy.Ask '#!/bin/sh
exec sleep 900'
svc $P-b rcqw2.Echo '#!/bin/sh
echo "${#QREXEC_SERVICE_ARGUMENT}"'; svc $P-b rcqw2.Svc '#!/bin/sh
echo registered call works'
startall $P-f $P-s256 $P-s261a $P-p261d $P-s261e
abort_if_failed

echo; echo "== #262 before (stock script)"
ns_test "stock 4.3.15 script"

echo; echo "== #261 before: stock dom0 daemons"
echo "-- case 1: the 4.3.15 agent in $P-s261a calls a service with a 4,500-byte argument"
inq $P-s261a "timeout 30 qrexec-client-vm $P-b rcqw2.Echo+$LONG; echo caller exit=\$?"
sleep 3; dstate $P-s261a; dlog $P-s261a
inq $P-s261a true 30
echo "-- case 1b: the #261 agent in $P-p261d, stock dom0 daemon: a short call, then the 4,500-byte argument"
inq $P-p261d "timeout 30 qrexec-client-vm $P-b rcqw2.Echo+short; echo caller exit=\$?"
inq $P-p261d "timeout 30 qrexec-client-vm $P-b rcqw2.Echo+$LONG; echo caller exit=\$?"
sleep 3; dstate $P-p261d; dlog $P-p261d
echo "-- case 3 stock: dom0 qrexec-client sends a 5,000-byte command line to $P-s261e"
dstate $P-s261e
out=$(timeout 30 qrexec-client -d $P-s261e "user:echo $CMD5K | wc -c" < /dev/null 2>&1); echo "  qrexec-client exit=$? output: $(echo "$out" | tail -n 2 | tr '\n' ' ')"
sleep 3; dstate $P-s261e; dlog $P-s261e
for q in s261a p261d s261e; do qvm-kill $P-$q > /dev/null 2>&1; done

echo; echo "== #256: $P-s256 runs the stock daemon; $P-p256 is started while the #256 build is installed"
mkq $P-p256 fedora-44-xfce; qvm-prefs $P-p256 guivm $P-gui
lock "qubes-core-qrexec 4.3.15 + #256 revision, only while $P-p256 starts"
swap "#256" $D/rpms/256; startall $P-p256; restore; unlock
abort_if_failed
kill_case() {
  local v=$1 bg d kids i
  qvm-run -q --pass-io "$v" "s=\$(date +%s); timeout 60 qrexec-client-vm $P-b rcqw2.Ask < /dev/null > /tmp/a.out 2>&1; rc=\$?; echo \"  caller exit=\$rc after \$(( \$(date +%s)-s )) s (124 = still waiting at 60 s)\"; sed 's/^/    out: /' /tmp/a.out" &
  bg=$!
  d=$(dpid "$v"); kids=""
  for i in $(seq 60); do kids=$(pgrep -P "$d" | tr '\n' ' '); [ -n "$kids" ] && break; sleep 0.5; done
  echo "  $v: daemon $d, policy handler(s) waiting at ask: ${kids:-none}"
  for k in $kids; do kill -9 "$k" && echo "  killed handler $k at $(date -u +%T)"; done
  wait $bg
  dlog "$v" 1
}
for v in $P-s256 $P-p256; do echo "-- $(dstate $v)"; kill_case $v; done
echo "-- three more killed handlers on $P-p256, then 20 allowed calls and a denied one"
for i in 1 2 3; do kill_case $P-p256 > /dev/null; done
inq $P-p256 "ok=0; for i in \$(seq 20); do [ \"\$(timeout 20 qrexec-client-vm $P-b rcqw2.Echo+x)\" = 1 ] && ok=\$((ok+1)); done; echo \"20 allowed calls, \$ok returned the service output\"; timeout 20 qrexec-client-vm $P-b rcqw2.Denied; echo \"denied call exit=\$?\""
echo "  $(dstate $P-p256); 'killed by signal' lines in its log: $(grep -ac 'killed by signal' /var/log/qubes/qrexec.$P-p256.log)"
qvm-run -q -u root --pass-io $P-gui 'pkill -f "sleep 900"'
qvm-kill $P-s256 $P-p256 > /dev/null 2>&1

echo; echo "== #261 after: $P-p261c, $P-p261t (#261 agent) and $P-s261t, $P-s261u (4.3.15 agent) start while the #261 build is installed"
mkq $P-p261c $P-t261; mkq $P-p261t $P-t261; mkq $P-s261t fedora-44-xfce; mkq $P-s261u fedora-44-xfce
lock "qubes-core-qrexec 4.3.15 + #261 revision, only while $P-p261c, $P-p261t, $P-s261t and $P-s261u start"
swap "#261" $D/rpms/261; startall $P-p261c $P-p261t $P-s261t $P-s261u; restore; unlock
abort_if_failed
for q in p261t s261t s261u; do svc $P-$q rcqw2.Echo '#!/bin/sh
echo "${#QREXEC_SERVICE_ARGUMENT}"'; done
echo "-- case 2: #261 on both sides, 4,500-byte argument"
dstate $P-p261c; dstate $P-p261t
inq $P-p261c "timeout 30 qrexec-client-vm $P-p261t rcqw2.Echo+$LONG; echo caller exit=\$?"
dstate $P-p261c; dstate $P-p261t
echo "-- case 3: dom0 qrexec-client sends a 5,000-byte command line to $P-p261t, explicit user and DEFAULT"
for u in user DEFAULT; do out=$(timeout 30 qrexec-client -d $P-p261t "$u:echo $CMD5K | wc -c" < /dev/null 2>&1); echo "  $u: exit=$? output: $(echo "$out" | tail -n 1)"; done
dstate $P-p261t
echo "-- normal calls: short arguments between #261 and 4.3.15 agents"
inq $P-p261c "for t in $P-p261t $P-s261t $P-b; do echo \"\$t: \$(timeout 20 qrexec-client-vm \$t rcqw2.Echo+short) exit=\$?\"; done"
inq $P-b "echo \"$P-p261t: \$(timeout 20 qrexec-client-vm $P-p261t rcqw2.Echo+short) exit=\$?\""
inq $P-p261t "echo qvm-run to the #261 agent works"
echo "-- case 4 (dom0 updated, target qube still on the 4.3.15 agent): $P-p261c calls $P-s261t with a 4,500-byte argument"
dstate $P-s261t
inq $P-p261c "timeout 30 qrexec-client-vm $P-s261t rcqw2.Echo+$LONG; echo caller exit=\$?"
sleep 3; dstate $P-p261c; dstate $P-s261t; dlog $P-s261t 3
inq $P-s261t true 30
inq $P-p261c "echo \"caller still has qrexec: \$(timeout 20 qrexec-client-vm $P-b rcqw2.Echo+short)\""
echo "-- case 5 (dom0 updated, target qube still on the 4.3.15 agent): dom0 qrexec-client sends a 5,000-byte command line to $P-s261u"
dstate $P-s261u
out=$(timeout 30 qrexec-client -d $P-s261u "user:echo $CMD5K | wc -c" < /dev/null 2>&1); echo "  qrexec-client exit=$? output: $(echo "$out" | tail -n 2 | tr '\n' ' ')"
sleep 3; dstate $P-s261u; dlog $P-s261u 3
inq $P-s261u true 30
for q in p261c p261t s261t s261u; do qvm-kill $P-$q > /dev/null 2>&1; done

echo; echo "== #262 after: the #262 script is installed while these calls run ($P-b registers arguments for $P-f)"
lock "qubes-core-qrexec 4.3.15 + #262 revision, only while the policy.RegisterArgument calls of this test run"
swap "#262" $D/rpms/262
echo "  policy.RegisterArgument sha256 (first 16): $(sha256sum /etc/qubes-rpc/policy.RegisterArgument | cut -c1-16)"
echo "-- service name with + (rcqw2.Svc+bad)"
inq $P-b "printf KEY1 | timeout 30 qrexec-client-vm $P-f policy.RegisterArgument+rcqw2.Svc+bad; echo exit=\$?"
echo "  60-registered-arguments.policy: $(cat /etc/qubes/policy.d/60-registered-arguments.policy 2>&1)"
inq $P-f "echo \"a call after it (the policy still loads): \$(timeout 20 qrexec-client-vm $P-b rcqw2.Echo+x) exit=\$?\""
echo "-- normal registration, the registered call, a second registration"
inq $P-b "printf KEY1 | timeout 30 qrexec-client-vm $P-f policy.RegisterArgument+rcqw2.Svc; echo exit=\$?"
echo "  60-registered-arguments.policy: $(cat /etc/qubes/policy.d/60-registered-arguments.policy 2>&1)"
inq $P-f "timeout 20 qrexec-client-vm $P-b rcqw2.Svc+KEY1; echo exit=\$?"
inq $P-b "printf KEY1 | timeout 30 qrexec-client-vm $P-f policy.RegisterArgument+rcqw2.Svc; echo exit=\$?"
echo "  policy-register.log: $(tail -n 4 /var/log/qubes/policy-register.log | tr '\n' '|')"
ns_test "#262 script"
restore; unlock

echo; echo "== cleanup $(date -u +%FT%TZ)"
cleanup
echo "== done $(date -u +%FT%TZ)"
