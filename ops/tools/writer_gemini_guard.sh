#!/bin/bash
L=/home/user/sec/ledger
R=/srv/qubes-lab/runs/completion-20261212
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
HOSTS="aws2 lanes4"
while true; do
  for host in $HOSTS; do
    out=$(timeout 120 ssh -n "${SSHO[@]}" "$host" 'python3 /srv/lanes/writer_gemini_guard.py' 2>/dev/null)
    while read -r tag lane since; do
      [ "$tag" = ON-GEMINI ] || continue
      timeout 120 ssh -n "${SSHO[@]}" "$host" "bash /srv/lanes/lane_stop.sh $lane" > /dev/null 2>&1
      note="$L/briefs/RESUME-$lane-gemini-$(date -u +%H%M).md"
      cat > "$note" <<EOF
An Anthropic availability error (for example a short "out of credit" error) made the fallback chain run your turns on Gemini from $since until the orchestrator's writer guard stopped you. Gemini never writes what we submit. Redo, as Claude, every file you wrote or changed since $since (patches, commit messages, decisions, texts, bundles, queue items, NOTES.md and SUMMARY.md entries), starting from your last Claude-written state; treat the Gemini-written versions as notes to check, not text to keep, and list in SUMMARY.md which files you rewrote and the Gemini span. Then continue as briefed and write STATUS last.
If another provider error moves you off Claude, stop at once and write STATUS \`blocked: credit fallback again at <time>\` instead of continuing.
EOF
      sed -i "/^$lane /d" "$L/lane_status.state"
      setsid nohup bash -c "LANE_HOST=$host bash $L/resume_when_idle.sh $lane $note >> $L/writer_guard.log 2>&1; sed -i '/^$lane /d' $L/lane_status.state" > /dev/null 2>&1 < /dev/null &
      echo "WRITER-GUARD stopped $lane ($host, on Gemini since $since); resume on its own model queued with $note"
    done <<< "$out"
  done
  sleep 60
done
