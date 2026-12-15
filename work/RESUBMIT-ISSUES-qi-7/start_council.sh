#!/bin/bash
set -u
n="$1"; round="$2"
L=/srv/lanes/RESUBMIT-ISSUES-qi-7
d="$L/ISSUE-qubes-issues-$n"
title="$(cat "$d/title.current.txt")"
sc="$d/style-check.round-$round.txt"
{
  echo "\$ style-check --kind issue --repo QubesOS/qubes-issues --title \"$title\" body.md"
  ~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo QubesOS/qubes-issues --title "$title" "$d/body.md"
  echo "exit $?"
} > "$sc" 2>&1
grep -q '^exit 0$' "$sc" || { echo "style check failed for $n, not starting"; cat "$sc"; exit 1; }
[ -f "$d/question-round-$round.txt" ] || { echo "no question-round-$round.txt for $n"; exit 1; }
# Only the setsid command goes to the background: backgrounding a whole "cd && ..." list leaves a
# subshell that keeps the caller's stdout open until the round ends.
cd /srv/lanes/council || exit 1
setsid nohup bash "$L/run_council.sh" "$n" "$round" </dev/null >/dev/null 2>&1 &
echo "started council for $n round $round"
