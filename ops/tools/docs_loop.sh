#!/bin/bash
L=/home/user/sec/ledger
B=$L/briefs
R=/srv/qubes-lab/runs/completion-20261212
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
STATE=$L/docs_loop.state
touch "$STATE"
# Prints the lanes among $1 whose lab-host lane dir $d passes the shell test $2 ($s holds the first four letters of its
# STATUS, lowercased). Fails when ssh fails or the answer stops before END, so a dropped connection never reads as "no lanes".
lab_lanes() {
  local out
  out=$(timeout 120 ssh -n "${SSHO[@]}" aws "for x in $1; do d=$R/\$x; s=\$(head -c 4 \$d/STATUS 2>/dev/null | tr A-Z a-z); $2 && echo \$x; done; echo END" 2>/dev/null) || return
  [ "${out##*$'\n'}" = END ] || return 1
  printf '%s' "${out%END}"
}
# Reads the state and the rewrite queue's lanes into $state and $rw_lanes, once per pass. A read error, a state line
# that isn't a whole record, or a queue without whole entries (blank and # lines are skipped, as lane_queue.py does)
# skips the pass, so a failed or cut-off read never looks like "no refresh yet" or "no rewrite lane pending".
read_inputs() {
  local queue bad
  if ! state=$(cat "$STATE"); then
    bad="cannot read $STATE"
  elif bad=$(printf '%s' "$state" | grep -m 1 -vxE 'failed [A-Za-z0-9._-]+|refresh [0-9]+ DOCS-REFRESH-[0-9]{8}-[0-9]{4}'); [ -n "$bad" ]; then
    bad="$STATE has a line that isn't a whole record: $bad"
  elif ! queue=$(grep -v -e '^#' -e '^[[:space:]]*$' "$L/docs.queue"); then
    bad="cannot read $L/docs.queue, or it has no entry"
  elif bad=$(printf '%s' "$queue" | grep -m 1 -vE '^[A-Za-z0-9._-]+ +[^ ]+ +[^ ]+ +[^ ]+'); [ -n "$bad" ]; then
    bad="$L/docs.queue has an entry that isn't whole: $bad"
  else
    rw_lanes=$(cut -d' ' -f1 <<< "$queue" | tr '\n' ' ')
    return 0
  fi
  echo "DOCS-PUBLISH-FAIL docs_loop: $bad; nothing published or started this pass"
  return 1
}
# Starts the refresh lane once no rewrite lane is pending. Only remote_lane.sh's exit 0 with its exact receipt counts as
# a start, and DOCS-REFRESH-STARTED goes out only once the state holds its record (the three refreshes marked on 16-17
# Dec never started: none reached lane_hosts.map). A refresh that doesn't start is reported under DOCS-PUBLISH-FAIL,
# which the docs monitor's filter matches, and the next pass tries again.
start_refresh() {
  local pending watch unrec lane since res rc receipt host=aws2 model=anthropic/claude-fable-5-2 think=max
  pending=$(lab_lanes "$rw_lanes" '[ "$s" != done ]') || {
    echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: refresh due but not launched, the lab status check failed (exit $?); next pass tries again"
    return
  }
  [ -z "$pending" ] || return 0
  # remote_lane.sh lists each lane it started in lane_status.watch, so a refresh listed there but not recorded here
  # started without a record: start no other until someone records it.
  watch=$(cat "$L/lane_status.watch") || { echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: refresh due but not launched, cannot read $L/lane_status.watch; next pass tries again"; return; }
  unrec=$(grep -xE 'DOCS-REFRESH-[0-9]{8}-[0-9]{4}' <<< "$watch" | tail -n 1)
  if [ -n "$unrec" ] && ! grep -qx "refresh [0-9]* $unrec" <<< "$state"; then
    echo "DOCS-PUBLISH-FAIL $unrec: refresh started (lane_status.watch lists it) but $STATE has no record of it, so no new refresh starts. Check the lane, then append \"refresh $(date -u -d "${unrec:13:8} ${unrec:22:2}:${unrec:24:2}" +%s) $unrec\" to $STATE"
    return
  fi
  [ -w "$STATE" ] || { echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: refresh due but not launched, $STATE isn't writable, so a start couldn't be recorded; next pass tries again"; return; }
  lane="DOCS-REFRESH-$(date -u +%Y%m%d-%H%M)"
  since=$(date -u -d "@${last:-$(( now - 21600 ))}" +%Y-%m-%dT%H:%MZ)
  if ! { cat "$B/REMOTE-LANE-HEADER.md" && sed -e "s/{LANE}/$lane/g" -e "s/{SINCE}/$since/g" "$B/DOCS-REFRESH.template.md"; } > "$B/$lane.remote.md"; then
    rm -f "$B/$lane.remote.md"
    echo "DOCS-PUBLISH-FAIL $lane: refresh not launched, its brief could not be built; next pass tries again"
    return
  fi
  res=$(LANE_HOST=$host WRITER_LANE=1 timeout 240 bash "$L/remote_lane.sh" "$lane" "$model" "$think" "$B/$lane.remote.md" "$B/DOCS-FABLE.template.md" 2>&1 </dev/null)
  rc=$?
  receipt=${res##*$'\n'}
  if [ "$rc" -ne 0 ] || [ "$receipt" != "REMOTE-LANE-STARTED $lane $model $think ($host)" ]; then
    [ "$res" = "$receipt" ] || printf '%s\n' "${res%$'\n'*}" | sed 's/^/  remote_lane.sh: /'
    echo "DOCS-PUBLISH-FAIL $lane: refresh launch failed, not recorded (remote_lane.sh exit $rc); next pass tries again. Last line: ${receipt:-none}"
    return
  fi
  if ! { echo "refresh $now $lane" >> "$STATE" && grep -qxF "refresh $now $lane" "$STATE"; }; then
    echo "DOCS-PUBLISH-FAIL $lane: refresh started ($receipt) but not recorded in $STATE; the docs loop stops so it can't start it again. Append \"refresh $now $lane\" to $STATE, then restart the loop"
    exit 1
  fi
  echo "DOCS-REFRESH-STARTED $lane since $since: $receipt"
}
while true; do
  read_inputs || { sleep 300; continue; }
  lanes=$( { printf '%s\n' $rw_lanes; cut -d' ' -f1 "$L/findings.queue" 2>/dev/null; grep -o 'DOCS-REFRESH-[0-9-]*' <<< "$state"; } | sort -u | tr '\n' ' ')
  done_lanes=$(lab_lanes "$lanes" '[ "$s" = done ] && [ ! -f "$d/PUBLISHED.md" ]') || echo "docs_loop: lab status check failed (exit $?), nothing published this pass"
  for lane in $done_lanes; do
    grep -qx "failed $lane" <<< "$state" && continue
    out=$(timeout 1800 python3 "$L/docs_publish.py" "$lane" 2>&1 | tail -n 1)
    echo "$out"
    # A checkout left dirty by another publisher (the lab-data mirror, 16 Dec 01:2xZ) is a collision, not a verdict on the lane: retry next pass.
    case "$out" in *"tracker checkout has uncommitted changes"*) ;; DOCS-PUBLISH-FAIL*) echo "failed $lane" >> "$STATE" ;; esac
  done
  last=$(grep '^refresh ' <<< "$state" | tail -n 1 | cut -d' ' -f2)
  now=$(date -u +%s)
  [ $(( now - ${last:-0} )) -ge 21600 ] && start_refresh
  sleep 300
done
