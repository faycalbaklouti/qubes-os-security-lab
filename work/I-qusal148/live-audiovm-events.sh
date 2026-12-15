#!/bin/bash
# Lane I live check: which audiovm property events reach an audio qube, and does
# filtering out the property-pre-* events log errors or notifications in dom0.
set -u
POL=/etc/qubes/policy.d/08-lanei-audio-test.policy
WORK=/tmp/lanei
mkdir -p "$WORK"
cleanup() {
  rm -f "$POL"
  qvm-shutdown --wait --timeout 60 lanei-aud >/dev/null 2>&1
  qvm-remove -f lanei-cli >/dev/null 2>&1
  qvm-remove -f lanei-aud >/dev/null 2>&1
  echo "cleanup: policy file present: $(test -e "$POL" && echo yes || echo no);" \
    "qubes left: $(qvm-ls --raw-list | grep -c '^lanei-')"
}
trap cleanup EXIT

base_rules='admin.Events * lanei-aud @adminvm allow target=dom0'
deny_rule='admin.Events * lanei-aud @anyvm deny'

cat > "$WORK/colon.policy" <<'EOF'
admin.Events +property-pre-set:audiovm lanei-aud @tag:audiovm-lanei-aud allow target=dom0
admin.Events +property-set:audiovm lanei-aud @tag:audiovm-lanei-aud allow target=dom0
EOF
printf '%s\n' "$base_rules" "$deny_rule" > "$WORK/phaseA.policy"
printf '%s\n' "$base_rules" \
  'admin.Events +property-set_audiovm lanei-aud @tag:audiovm-lanei-aud allow target=dom0' \
  'admin.Events +property-reset_audiovm lanei-aud @tag:audiovm-lanei-aud allow target=dom0' \
  "$deny_rule" > "$WORK/phaseB.policy"

echo "== versions"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client
echo "== lint: colon form (as in PR head)"
qubes-policy-lint "$WORK/colon.policy"; echo "exit=$?"
echo "== lint: underscore forms"
qubes-policy-lint "$WORK/phaseA.policy"; echo "exit=$?"
qubes-policy-lint "$WORK/phaseB.policy" || { echo "phaseB lint failed, abort"; exit 1; }
echo "exit=0"

qvm-create -q --class AppVM --template fedora-44-xfce --label red lanei-aud
qvm-create -q --class AppVM --template fedora-44-xfce --label red lanei-cli
qvm-tags lanei-cli add audiovm-lanei-aud
qvm-prefs lanei-aud qrexec_timeout 480
qvm-start -q lanei-aud || { echo "lanei-aud failed to start"; tail -n 15 /var/log/xen/console/guest-lanei-aud.log; exit 1; }

run_phase() {
  local name=$1
  cp "$WORK/$name.policy" "$POL"
  sleep 3
  local since; since=$(date '+%Y-%m-%d %H:%M:%S')
  qvm-run -q --no-gui lanei-aud \
    "rm -f /tmp/ev.bin; (timeout 25 qrexec-client-vm dom0 admin.Events < /dev/null > /tmp/ev.bin 2>/tmp/ev.err &)"
  sleep 4
  qvm-prefs lanei-cli audiovm lanei-aud
  sleep 2
  qvm-prefs lanei-cli audiovm dom0
  sleep 2
  qvm-prefs -D lanei-cli audiovm
  sleep 22
  echo "== $name: events received by lanei-aud (subject lanei-cli)"
  qvm-run -q --no-gui -p lanei-aud \
    "tr '\0' ' ' < /tmp/ev.bin | grep -o 'lanei-cli [a-z:_-]*' | sort | uniq -c; echo stderr: \$(cat /tmp/ev.err)"
  echo "== $name: dom0 journal since $since (qubesd, qrexec policy daemon, notifications)"
  journalctl -q --since "$since" -o cat \
    -u qubesd -u qubes-qrexec-policy-daemon -t qrexec-policy-daemon -t qubesd -t qubes-notify 2>/dev/null \
    | grep -v -E 'pam_unix|Started|session' | head -40
  echo "(journal lines: $(journalctl -q --since "$since" -o cat -u qubesd -u qubes-qrexec-policy-daemon 2>/dev/null | wc -l))"
  echo "== $name: any 'denied' / error lines anywhere in the journal"
  journalctl -q --since "$since" -o cat 2>/dev/null | grep -i -E 'denied|error|traceback|policy' | head -20
}
run_phase phaseA
run_phase phaseB
