#!/bin/bash
L=/home/user/sec/ledger
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
HOSTS=${WRITER_GUARD_HOSTS:-aws2}
while true; do
  for host in $HOSTS; do
    out=$(timeout 120 ssh -n "${SSHO[@]}" "$host" 'python3 /srv/lanes/writer_gemini_guard.py' 2>/dev/null)
    while read -r tag lane since; do
      [ "$tag" = ON-GEMINI ] || continue
      timeout 120 ssh -n "${SSHO[@]}" "$host" "bash /srv/lanes/lane_stop.sh $lane" > /dev/null 2>&1
      note="$L/briefs/RESUME-$lane-gemini-$(date -u +%H%M).md"
      cat > "$note" <<EOF
The writer guard stopped this lane after it ran on a disallowed model from $since. Only Claude may write code. Only lanes marked prose-writer may also use GPT 6.3 Astra or GPT 6.2 Sol for prose. Never use Gemini for either.
Redo every file written or changed since $since (patches, commit messages, decisions, texts, bundles, queue items, NOTES.md and SUMMARY.md entries) from the last allowed state. Use the intervening versions only as notes to check. List the files and time span in SUMMARY.md. Then continue as briefed and write STATUS last.
If you switch to a disallowed model again, stop at once and write STATUS \`blocked: credit fallback again at <time>\`.
EOF
      sed -i "/^$lane /d" "$L/lane_status.state"
      setsid nohup bash -c "LANE_HOST=$host bash $L/resume_when_idle.sh $lane $note >> $L/writer_guard.log 2>&1; sed -i '/^$lane /d' $L/lane_status.state" > /dev/null 2>&1 < /dev/null &
      echo "WRITER-GUARD stopped $lane ($host, disallowed model since $since); resume on its own model queued with $note"
    done <<< "$out"
  done
  sleep 60
done
