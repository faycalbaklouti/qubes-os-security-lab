#!/bin/bash
L=/home/user/sec/ledger
B=$L/briefs
R=/srv/qubes-lab/runs/completion-20261212
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
STATE=$L/docs_loop.state
LAUNCH=$L/docs_loop.launch
touch "$STATE"
# Prints the lanes among $1 whose lab-host lane dir $d passes the shell test $2 ($s holds the first four letters of its
# STATUS, lowercased). Fails when ssh fails or the answer stops before END, so a dropped connection never reads as "no lanes".
lab_lanes() {
  local out
  out=$(timeout 120 ssh -n "${SSHO[@]}" aws "for x in $1; do d=$R/\$x; s=\$(head -c 4 \$d/STATUS 2>/dev/null | tr A-Z a-z); $2 && echo \$x; done; echo END" 2>/dev/null) || return
  [ "${out##*$'\n'}" = END ] || return 1
  printf '%s' "${out%END}"
}
# Sets the array $lines to the lines of $1 that aren't empty. The shell splits them itself: a helper command that fails
# in a pipe prints nothing, and that would read as "no such line".
split_lines() {
  local - IFS=$'\n'
  set -f
  lines=($1)
}
# Reads the state and the rewrite and findings queues once per pass, into $rw_lanes (the rewrite lanes), $lanes (every
# lane to publish), $refreshes and $failed (the lanes of those state records, each with a space on both sides) and $last
# (the time in the newest refresh record, empty before the first). A read error, a state line that isn't a whole record,
# a state whose last line has no newline (a write cut off, which the next record would join; the read keeps that
# newline with a trailing dot), or a rewrite queue without whole entries (blank and # lines are skipped, as
# lane_queue.py does) skips the pass, so a failed or cut-off read or write never looks like "no refresh yet" or "no
# rewrite lane pending".
read_inputs() {
  local state queue findings= line bad= lines fq=()
  local record='^(failed ([A-Za-z0-9._-]+)|refresh ([0-9]+) (DOCS-REFRESH-[0-9]{8}-[0-9]{4}))$'
  local entry='^([A-Za-z0-9._-]+) +[^ ]+ +[^ ]+ +[^ ]+'
  rw_lanes= refreshes=' ' failed=' ' last=
  if ! state=$(cat "$STATE" && echo .); then
    bad="cannot read $STATE"
  elif state=${state%.}; [[ -n $state && $state != *$'\n' ]]; then
    bad="$STATE doesn't end in a newline, so its last line may be cut off"
  elif ! queue=$(cat "$L/docs.queue"); then
    bad="cannot read $L/docs.queue, or it has no entry"
  elif [ -e "$L/findings.queue" ] && ! findings=$(cat "$L/findings.queue"); then
    bad="cannot read $L/findings.queue"
  else
    split_lines "$state"
    for line in "${lines[@]}"; do
      [[ $line =~ $record ]] || { bad="$STATE has a line that isn't a whole record: $line"; break; }
      case $line in
        failed*) failed+="${BASH_REMATCH[2]} " ;;
        refresh*) last=${BASH_REMATCH[3]} refreshes+="${BASH_REMATCH[4]} " ;;
      esac
    done
    split_lines "$queue"
    for line in "${lines[@]}"; do
      [ -z "$bad" ] || break
      [[ $line = '#'* || $line =~ ^[[:space:]]*$ ]] && continue
      [[ $line =~ $entry ]] || { bad="$L/docs.queue has an entry that isn't whole: $line"; break; }
      rw_lanes+="${BASH_REMATCH[1]} "
    done
    split_lines "$findings"
    for line in "${lines[@]}"; do fq+=("${line%% *}"); done
    [ -n "$bad$rw_lanes" ] || bad="cannot read $L/docs.queue, or it has no entry"
    if [ -z "$bad" ] && lanes=$(printf '%s\n' $rw_lanes $refreshes "${fq[@]}" | sort -u); then
      lanes=${lanes//$'\n'/ }
      return 0
    fi
    bad=${bad:-"cannot sort the lanes to publish"}
  fi
  echo "DOCS-PUBLISH-FAIL docs_loop: $bad; nothing published or started this pass"
  return 1
}
# Starts the refresh lane once no rewrite lane is pending. Only remote_lane.sh's exit 0 with its exact receipt counts as
# a start, and DOCS-REFRESH-STARTED goes out only once the state holds its record (the three refreshes marked on 16-17
# Dec never started: none reached lane_hosts.map). A refresh that doesn't start is reported under DOCS-PUBLISH-FAIL,
# which the docs monitor's filter matches; the next pass tries again unless the launch may have started the lane.
start_refresh() {
  local pending watch line lines unrec= mark lane since res rc receipt host=aws2 model=ai-gateway/openrouter/anthropic/claude-sonnet-5.6 think=high
  local st ts age
  pending=$(lab_lanes "$rw_lanes" '[ "$s" != done ]') || {
    echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: refresh due but not launched, the lab status check failed (exit $?); next pass tries again"
    return
  }
  [ -z "$pending" ] || return 0
  # remote_lane.sh lists each lane it started in lane_status.watch, so a refresh listed there but not recorded here
  # started without a record: start no other until someone records it.
  watch=$(cat "$L/lane_status.watch") || { echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: refresh due but not launched, cannot read $L/lane_status.watch; next pass tries again"; return; }
  split_lines "$watch"
  for line in "${lines[@]}"; do [[ $line =~ ^DOCS-REFRESH-[0-9]{8}-[0-9]{4}$ ]] && unrec=$line; done
  if [ -n "$unrec" ] && [[ $refreshes != *" $unrec "* ]]; then
    echo "DOCS-PUBLISH-FAIL $unrec: refresh started (lane_status.watch lists it) but $STATE has no record of it, so no new refresh starts. Check the lane, then append \"refresh $(date -u -d "${unrec:13:8} ${unrec:22:2}:${unrec:24:2}" +%s) $unrec\" to $STATE"
    return
  fi
  # remote_lane.sh can also start the lane and fail before it lists it there or prints its receipt (a connection
  # dropped after the dispatch, or its timeout). So each launch puts its record in $LAUNCH first, and only a recorded
  # start or remote_lane.sh's NOT-STARTED removes it: while it holds a record the state lacks, no refresh starts, in
  # this pass or after a restart. The record is written beside $LAUNCH and linked into place, so a failed write leaves
  # no $LAUNCH. One without a whole record (a host crash, a hand edit) still blocks: a lane may have started after it.
  if [ -e "$LAUNCH" ]; then
    if ! mark=$(cat "$LAUNCH") || [[ ! $mark =~ ^refresh\ [0-9]+\ (DOCS-REFRESH-[0-9]{8}-[0-9]{4})$ ]]; then
      echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: refresh due but not launched, $LAUNCH holds no whole launch record (\"$mark\"), so a lane may have started after it. Check the newest DOCS-REFRESH lane; if it started, append its record to $STATE. Then delete $LAUNCH"
      return
    fi
    if [[ $refreshes != *" ${BASH_REMATCH[1]} "* ]]; then
      echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: refresh due but not launched, $LAUNCH holds \"$mark\" from a launch that ended without a verified start, so that lane may run. Check it; if it started, append that record to $STATE, else delete $LAUNCH"
      return
    fi
    rm -f "$LAUNCH"
  fi
  [ -w "$STATE" ] || { echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: refresh due but not launched, $STATE isn't writable, so a start couldn't be recorded; next pass tries again"; return; }
  if ! lane=DOCS-REFRESH-$(date -u +%Y%m%d-%H%M) || [[ ! $lane =~ ^DOCS-REFRESH-[0-9]{8}-[0-9]{4}$ ]] ||
    ! since=$(date -u -d "@${last:-$(( 10#$now - 21600 ))}" +%Y-%m-%dT%H:%MZ) ||
    [[ ! $since =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}Z$ ]]; then
    echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: refresh due but not launched, cannot read the clock; next pass tries again"
    return
  fi
  if ! { cat "$B/REMOTE-LANE-HEADER.md" && sed -e "s/{LANE}/$lane/g" -e "s/{SINCE}/$since/g" "$B/DOCS-REFRESH.template.md"; } > "$B/$lane.remote.md"; then
    rm -f "$B/$lane.remote.md"
    echo "DOCS-PUBLISH-FAIL $lane: refresh not launched, its brief could not be built; next pass tries again"
    return
  fi
  if ! { echo "refresh $now $lane" > "$LAUNCH.$$" && ln -T "$LAUNCH.$$" "$LAUNCH"; }; then
    rm -f "$LAUNCH.$$"
    echo "DOCS-PUBLISH-FAIL $lane: refresh not launched, $LAUNCH could not be created; next pass tries again"
    return
  fi
  rm -f "$LAUNCH.$$"
  if { read -r st ts _ < "$L/fable.state"; } 2>/dev/null && [[ $st == down && $ts =~ ^[0-9]+$ ]]; then
    age=$(( $(date +%s) - 10#$ts ))
    if (( age >= 0 && age < 1800 )); then
      model=openai/gpt-6.3-astra think=high
    fi
  fi
  res=$(LANE_HOST=$host WRITER_LANE=1 PROSE_WRITER_LANE=1 timeout 240 bash "$L/remote_lane.sh" "$lane" "$model" "$think" "$B/$lane.remote.md" "$B/DOCS-FABLE.template.md" 2>&1 </dev/null)
  rc=$?
  receipt=${res##*$'\n'}
  if [ "$rc" -ne 0 ] || [ "$receipt" != "REMOTE-LANE-STARTED $lane $model $think ($host)" ]; then
    [ "$res" = "$receipt" ] || printf '%s\n' "${res%$'\n'*}" | sed 's/^/  remote_lane.sh: /'
    # remote_lane.sh exits 1 with NOT-STARTED only before it dispatches anything.
    if [ "$rc" = 1 ] && [[ $receipt = "NOT-STARTED $lane: "*"; nothing changed" ]] && rm -f "$LAUNCH"; then
      echo "DOCS-PUBLISH-FAIL $lane: refresh launch failed, not recorded (remote_lane.sh exit $rc); next pass tries again. Last line: ${receipt:-none}"
    else
      echo "DOCS-PUBLISH-FAIL $lane: refresh launch ended without its receipt (remote_lane.sh exit $rc) and may have started the lane, so $LAUNCH keeps its record and no new refresh starts until someone checks it. Last line: ${receipt:-none}"
    fi
    return
  fi
  if ! { echo "refresh $now $lane" >> "$STATE" && grep -qxF "refresh $now $lane" "$STATE"; }; then
    echo "DOCS-PUBLISH-FAIL $lane: refresh started ($receipt) but not recorded in $STATE; the docs loop stops so it can't start it again. Append \"refresh $now $lane\" to $STATE, then restart the loop"
    exit 1
  fi
  rm -f "$LAUNCH"
  echo "DOCS-REFRESH-STARTED $lane since $since: $receipt"
}
while true; do
  read_inputs || { sleep 300; continue; }
  done_lanes=$(lab_lanes "$lanes" '[ "$s" = done ] && [ ! -f "$d/PUBLISHED.md" ]') || echo "docs_loop: lab status check failed (exit $?), nothing published this pass"
  unrecorded=
  for lane in $done_lanes; do
    [[ $failed = *" $lane "* ]] && continue
    out=$(timeout 1800 python3 "$L/docs_publish.py" "$lane" 2>&1)
    out=${out##*$'\n'}
    echo "$out"
    # A checkout left dirty by another publisher (the lab-data mirror, 16 Dec 01:2xZ) is a collision, not a verdict on the lane: retry next pass.
    case "$out" in
      *"tracker checkout has uncommitted changes"*) ;;
      DOCS-PUBLISH-FAIL*) { echo "failed $lane" >> "$STATE" && grep -qxF "failed $lane" "$STATE"; } || unrecorded+=" $lane" ;;
    esac
  done
  # A state write that failed may have cut its line, and a refresh record would join it: no refresh until the next pass
  # has read the state again.
  if [ -n "$unrecorded" ]; then
    echo "DOCS-PUBLISH-FAIL docs_loop: could not record the failed publish of$unrecorded in $STATE, so no refresh starts this pass; the next pass publishes again"
  elif ! now=$(date -u +%s) || [[ ! $now =~ ^[0-9]+$ ]]; then
    echo "DOCS-PUBLISH-FAIL DOCS-REFRESH: cannot read the clock, so no refresh starts this pass"
  elif (( 10#$now - 10#${last:-0} >= 21600 )); then
    start_refresh
  fi
  sleep 300
done
