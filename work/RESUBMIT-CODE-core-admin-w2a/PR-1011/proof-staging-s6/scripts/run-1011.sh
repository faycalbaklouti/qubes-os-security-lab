#!/bin/bash
# QubesOS/qubes-core-admin#1011: what happens when a qube starts with the IP address of a running qube on the
# same net qube, with whatever qubes-core-dom0 package is installed.
# usage: run-1011.sh <label> <core|backport|full>
set -u
source /root/test/lib.sh
source /root/test/lib2.sh
LABEL=$1 MODE=$2
N=test-net F=test-fw A=work B=work-clone D=test-dvm X=pair-a Y=pair-b
IP=10.137.77.33
T=$(qvm-prefs $F visible_gateway)
ping1() { r $1 "ping -c 1 -W 2 $T >/dev/null 2>&1 && echo 'ping $T: reply' || echo 'ping $T: no reply'"; }
states() { qvm-ls --raw-data --fields NAME,STATE,NETVM,IP "$@" 2>&1 | tr '\n' ' '; echo; }
fwstate() {
  echo "QubesDB in $F: /qubes-firewall/$IP/0000 = $(qubesdb-read -d $F /qubes-firewall/$IP/0000 2>&1)"
  echo "nftables in $F, rules for $IP: $(r $F "nft list chain ip qubes-firewall qbs-${IP//./-} 2>&1 | grep -E 'accept|drop|reject' | tr -s ' \t' ' ' | tr '\n' ';'")"
  echo "dom0, qvm-firewall $A list: $(qvm-firewall $A list | tail -n +2 | tr -s ' ' | tr '\n' ';')"
}
start() { echo "\$ qvm-start $1"; timeout 180 qvm-start $1 2>&1 | tail -3; echo "qvm-start exit code: ${PIPESTATUS[0]}"; }
drop() { local vm; for vm in "$@"; do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done; }
# setrule <qube> <action>: make this the qube's only firewall rule
setrule() { while [ "$(qvm-firewall $1 list | tail -n +2 | wc -l)" -gt 0 ]; do qvm-firewall $1 del --rule-no 0 || break; done
  qvm-firewall $1 add action=$2; }
clone() { echo "\$ qvm-clone $A $B"; qvm-clone -q $A $B 2>&1 | tail -2
  setrule $B accept
  echo "clone: ip=$(qvm-prefs $B ip) netvm=$(qvm-prefs $B netvm), rule: $(qvm-firewall $B list | tail -n +2 | tr -s ' ' | tr '\n' ';')"; }
# put the rules of the original back into the firewall qube after an arm in which the clone replaced them
reapply() { setrule $A drop; sleep 2; }

say "arm $LABEL ($MODE) on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-core-dom0; sha256sum $SITE/qubes/vm/mix/net.py
echo "lines with on_domain_pre_start_net in the installed net.py: $(grep -c on_domain_pre_start_net $SITE/qubes/vm/mix/net.py)"
qvm-check -q --running $A 2>/dev/null || timeout 180 qvm-start -q $A
for i in $(seq 1 40); do RT=20 r $A true >/dev/null 2>&1 && break; sleep 3; done
drop $B; reapply

say "1: $A runs behind $F with the manually set IP $IP and one firewall rule, drop"
states $N $F $A
fwstate; echo "from $A: $(ping1 $A)"

say "2: clone $A while it runs, give the clone an accept rule, start the clone"
SINCE=$(date '+%F %T')
clone
start $B
states $A $B
fwstate; echo "from $A: $(ping1 $A)"
qvm-check -q --running $B 2>/dev/null && echo "from $B: $(ping1 $B)"
echo "qubesd journal:"; journalctl -u qubesd --since "$SINCE" --no-pager -o cat | grep -E "$B.*(Start failed|Starting)" | sed 's/^/    /' | tail -4
drop $B; reapply
echo "after removing the clone and setting the rule of $A again:"; fwstate

if [ "$MODE" != core ]; then
say "R1: the clone starts once the original is halted"
clone
qvm-shutdown -q --wait --timeout 120 $A; states $A
start $B
states $A $B
echo "QubesDB in $F: /qubes-firewall/$IP/0000 = $(qubesdb-read -d $F /qubes-firewall/$IP/0000 2>&1)"
qvm-check -q --running $B 2>/dev/null && echo "from $B: $(ping1 $B)"
drop $B
start $A
for i in $(seq 1 40); do RT=20 r $A true >/dev/null 2>&1 && break; sleep 3; done
fwstate; echo "from $A: $(ping1 $A)"

say "R5: two disposables of $D at the same time (template_for_dispvms, manually set IP $(qvm-prefs $D ip))"
SINCE=$(date '+%F %T')
(timeout 150 qvm-run -q --no-gui --dispvm=$D 'sleep 60' >/dev/null 2>&1 &)
for i in $(seq 1 30); do [ "$(qvm-ls --raw-data --fields NAME,STATE,TEMPLATE | grep -c "|Running|$D\$")" -ge 1 ] && break; sleep 2; done
echo "first disposable: $(qvm-ls --raw-data --fields NAME,STATE,IP,TEMPLATE | grep "|$D\$" | tr '\n' ' ')"
for n in 1 2; do
  echo "\$ qvm-run -p --no-gui --dispvm=$D 'echo another disposable runs'"
  timeout 150 qvm-run -p --no-gui --dispvm=$D 'echo another disposable runs' 2>&1; echo "qvm-run exit code: $?"
done
echo "disposables of $D now: $(qvm-ls --raw-data --fields NAME,STATE,IP,TEMPLATE | grep "|$D\$" | tr '\n' ' ')"
echo "qubesd journal:"; journalctl -u qubesd --since "$SINCE" --no-pager -o cat | grep -E "disp[0-9]+.*Start failed" | sed 's/^/    /' | tail -4
for vm in $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep "|$D\$" | cut -d'|' -f1); do qvm-kill $vm >/dev/null 2>&1; done
sleep 5; echo "disposables of $D 5 s after killing the running ones: $(qvm-ls --raw-data --fields NAME,STATE,TEMPLATE | grep "|$D\$" | cut -d'|' -f1,2 | tr '\n' ' ')"
for vm in $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep "|$D\$" | cut -d'|' -f1); do qvm-remove -f $vm >/dev/null 2>&1; done

say "R6a: two halted qubes with one manually set IP ($(qvm-prefs $X ip)), both started before, started at the same moment"
(timeout 180 qvm-start $X > /tmp/test-x.out 2>&1; echo "qvm-start $X exit code: $?" >> /tmp/test-x.out) &
(timeout 180 qvm-start $Y > /tmp/test-y.out 2>&1; echo "qvm-start $Y exit code: $?" >> /tmp/test-y.out) &
wait
tail -n 2 /tmp/test-x.out /tmp/test-y.out | grep -v '^$'
states $X $Y
qvm-kill $X >/dev/null 2>&1; qvm-kill $Y >/dev/null 2>&1; sleep 3
fi

if [ "$MODE" = full ]; then
say "R2: a clone whose IP is reset to the automatic one runs beside the original"
clone; qvm-prefs --default $B ip; echo "clone: ip=$(qvm-prefs $B ip)"
start $B
states $A $B
fwstate
drop $B

say "R3: the same manually set IP behind another net qube"
clone; qvm-prefs $B netvm $N; echo "clone: ip=$(qvm-prefs $B ip) netvm=$(qvm-prefs $B netvm)"
start $B
states $A $B
fwstate
drop $B

say "R5b: preload-dispvm-max=2 on $D, watched for 100 s"
SINCE=$(date '+%F %T')
qvm-features $D preload-dispvm-max 2 2>&1 | tail -2
for t in 20 40 60 80 100; do sleep 20
  echo "t=${t}s preload list: '$(qvm-features $D preload-dispvm 2>/dev/null)'; disposables of $D: $(qvm-ls --raw-data --fields NAME,STATE,TEMPLATE | grep "|$D\$" | cut -d'|' -f1,2 | tr '\n' ' ')"
done
echo "qubesd journal in that time: $(journalctl -u qubesd --since "$SINCE" --no-pager -o cat | grep -c 'Start failed') 'Start failed' lines, $(journalctl -u qubesd --since "$SINCE" --no-pager -o cat | grep -c "Preloading '") 'Preloading' lines"
journalctl -u qubesd --since "$SINCE" --no-pager -o cat | grep -E "Start failed|Preloading '|preload event" | sed 's/^/    /' | head -12
qvm-features --unset $D preload-dispvm-max 2>&1 | tail -1; sleep 8
for vm in $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep "|$D\$" | cut -d'|' -f1); do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
sleep 5; echo "disposables of $D left: $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep -c "|$D\$"); preload list: '$(qvm-features $D preload-dispvm 2>/dev/null)'"

say "R5c: preload-dispvm-max=1 on $D, the preloaded disposable taken into use, the refill watched for 60 s"
SINCE=$(date '+%F %T')
qvm-features $D preload-dispvm-max 1 2>&1 | tail -2
for i in $(seq 1 45); do
  [ -n "$(qvm-features $D preload-dispvm 2>/dev/null)" ] && qvm-ls --raw-data --fields NAME,STATE,TEMPLATE | grep "|$D\$" | grep -q '|Paused|' && break; sleep 2; done
echo "before use: preload list '$(qvm-features $D preload-dispvm 2>/dev/null)'; disposables of $D: $(qvm-ls --raw-data --fields NAME,STATE,IP,TEMPLATE | grep "|$D\$" | cut -d'|' -f1-3 | tr '\n' ' ')"
echo "\$ qvm-run --no-gui --dispvm=$D 'sleep 50'   (in the background)"
(timeout 150 qvm-run -q --no-gui --dispvm=$D 'sleep 50' >/dev/null 2>&1 &)
for t in 10 20 30 40 50 60; do sleep 10
  echo "t=${t}s preload list: '$(qvm-features $D preload-dispvm 2>/dev/null)'; disposables of $D: $(qvm-ls --raw-data --fields NAME,STATE,IP,TEMPLATE | grep "|$D\$" | cut -d'|' -f1-3 | tr '\n' ' ')"
done
echo "qubesd journal in that time: $(journalctl -u qubesd --since "$SINCE" --no-pager -o cat | grep -c 'Start failed') 'Start failed' lines, $(journalctl -u qubesd --since "$SINCE" --no-pager -o cat | grep -c "Preloading '") 'Preloading' lines"
journalctl -u qubesd --since "$SINCE" --no-pager -o cat | grep -E "Start failed|Preloading '|preload event|Removing" | sed 's/^/    /' | head -14
qvm-features --unset $D preload-dispvm-max 2>&1 | tail -1; sleep 8
for vm in $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep "|$D\$" | cut -d'|' -f1); do qvm-kill $vm >/dev/null 2>&1; qvm-remove -f $vm >/dev/null 2>&1; done
sleep 5; echo "disposables of $D left: $(qvm-ls --raw-data --fields NAME,TEMPLATE | grep -c "|$D\$"); preload list: '$(qvm-features $D preload-dispvm 2>/dev/null)'"

say "R6b: two clones of $X that were never started, started at the same moment"
qvm-clone -q $X ${X}2 2>&1 | tail -1; qvm-clone -q $X ${X}3 2>&1 | tail -1
(timeout 180 qvm-start ${X}2 > /tmp/test-x.out 2>&1; echo "qvm-start ${X}2 exit code: $?" >> /tmp/test-x.out) &
(timeout 180 qvm-start ${X}3 > /tmp/test-y.out 2>&1; echo "qvm-start ${X}3 exit code: $?" >> /tmp/test-y.out) &
wait
tail -n 2 /tmp/test-x.out /tmp/test-y.out | grep -v '^$'
states ${X}2 ${X}3
drop ${X}2 ${X}3

say "R7: the private volume of $Y before and after a start attempt while $X runs with the same IP"
start $X
qvm-volume info $Y:private 2>&1 | grep -v -E '^(usage|is_outdated)' > /tmp/test-vol.before
start $Y
states $X $Y
qvm-kill $Y >/dev/null 2>&1; sleep 3; settle
qvm-volume info $Y:private 2>&1 | grep -v -E '^(usage|is_outdated)' > /tmp/test-vol.after
echo "qvm-volume info $Y:private, revisions before:"; sed -n '/revisions/,$p' /tmp/test-vol.before | sed 's/^/    /'
echo "revisions after:"; sed -n '/revisions/,$p' /tmp/test-vol.after | sed 's/^/    /'
diff -q /tmp/test-vol.before /tmp/test-vol.after >/dev/null && echo "volume info unchanged" || echo "volume info changed"
qvm-kill $X >/dev/null 2>&1; sleep 3
fi
rm -f /tmp/test-x.out /tmp/test-y.out /tmp/test-vol.before /tmp/test-vol.after
drop $B; reapply
say "end $LABEL"
