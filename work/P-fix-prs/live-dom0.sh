#!/bin/bash
# core-admin#1016 live check in the lab dom0. Expects /tmp/p1016/{qubes.GetDate,qvm-sync-clock}
# (branch version). Changes clockvm to dom0 for a few seconds and restores it.
set -u
D=/tmp/p1016
if [ "$(id -u)" = 0 ]; then U="runuser -u user --"; R=""; else U=""; R="sudo"; fi
echo "== versions"; rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client 2>&1
echo "id: $(id -un); running qubes: $(qvm-ls --running --raw-list | tr '\n' ' ')"
ORIG=$(qubes-prefs clockvm); echo "clockvm before: '$ORIG'"
NEWLOCKS=""
for f in /run/qubes/qubes.GetDate.lock /run/qubes/qvm-sync-clock.lock; do [ -e "$f" ] || NEWLOCKS="$NEWLOCKS $f"; done
restore() { $R qubes-prefs clockvm "$ORIG"; echo "clockvm restored: '$(qubes-prefs clockvm)'"; }

echo "== 1. real qubesadmin, read-only: klass of a dom0 object that was not listed first"
$U python3 -c 'import qubesadmin; vm = qubesadmin.Qubes().domains.get_blind("dom0"); print("klass =", vm.klass)' 2>&1 | tail -2
$U python3 -c 'import qubesadmin; print("name =", qubesadmin.Qubes().clockvm.name)' 2>&1 | tail -1

echo "== 2. clockvm = dom0 (temporarily)"
trap restore EXIT
$R qubes-prefs clockvm dom0; echo "clockvm now: '$(qubes-prefs clockvm)'"
echo "-- stock /etc/qubes-rpc/qubes.GetDate (main and the old PR head use clockvm.klass here)"
$U /etc/qubes-rpc/qubes.GetDate nanoseconds 2>&1 | tail -1; echo "rc=${PIPESTATUS[0]}"
echo "-- branch qubes.GetDate"
$U python3 $D/qubes.GetDate nanoseconds 2>&1 | tail -1; echo "rc=${PIPESTATUS[0]}"
echo "-- stock qvm-sync-clock (its dom0->dom0 call runs the stock qubes.GetDate)"
$R qvm-sync-clock 2>&1 | tail -1; echo "rc=${PIPESTATUS[0]}"
echo "-- branch qvm-sync-clock with the branch qubes.GetDate bind-mounted in a private mount namespace"
$R unshare -m sh -c "mount --bind $D/qubes.GetDate /etc/qubes-rpc/qubes.GetDate && python3 $D/qvm-sync-clock" 2>&1 | tail -1; echo "rc=${PIPESTATUS[0]}"
restore; trap - EXIT

echo "== 3. clockvm = '$ORIG' (stock setting), branch scripts"
if ! qvm-check -q --running "$ORIG"; then echo "$ORIG not running, skipping"; exit 0; fi
s=$(date +%s%N); $U python3 $D/qubes.GetDate nanoseconds 2>&1 | tail -1; echo "rc=${PIPESTATUS[0]} took=$(( ($(date +%s%N)-s)/1000000 )) ms"
ls -l /run/qubes/qubes.GetDate.lock
s=$(date +%s%N); $R python3 $D/qvm-sync-clock 2>&1 | tail -1; echo "rc=${PIPESTATUS[0]} took=$(( ($(date +%s%N)-s)/1000000 )) ms"
echo "-- 8 concurrent branch qubes.GetDate calls via $ORIG"
for i in 1 2 3 4 5 6 7 8; do ( $U python3 $D/qubes.GetDate nanoseconds > $D/c$i.out 2>&1; echo $? > $D/c$i.rc ) & done; wait
echo "valid dates: $(grep -lE '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9:]{8},[0-9]{9}\+00:00$' $D/c*.out | wc -l)/8 rcs: $(cat $D/c*.rc | sort | uniq -c | tr '\n' ' ')"

echo "== cleanup"
for f in $NEWLOCKS; do $R rm -f "$f"; done
rm -rf $D
echo "clockvm final: '$(qubes-prefs clockvm)'"
