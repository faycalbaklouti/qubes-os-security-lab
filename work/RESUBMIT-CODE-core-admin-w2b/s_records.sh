#!/bin/sh
cd /srv/qubes-lab/tracker || exit 1
echo "== tracker HEAD"; git log -1 --format='%H %cI %s' | cat
echo "== submissions.md rows"
grep -n -E 'qubes-core-admin(/pull/|#)(1014|1015|1016|1017|1018)\b' docs/submissions.md | cut -c1-600
echo "== tracker grep (files mentioning the PRs)"
grep -rl -E 'qubes-core-admin(/pull/|#)(1014|1015|1016|1017|1018)\b' --include='*.md' --include='*.json' . 2>/dev/null | head -60
echo "== JUDGE-QUEUE"
cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE || exit 1
for d in items claimed done held; do
  echo "-- $d"
  ls $d | grep -i -E '101[4-8]|core-admin' | head -60
  grep -l -r -E 'qubes-core-admin(/pull/|#)(1014|1015|1016|1017|1018)\b' $d 2>/dev/null | head -40
done
echo "== lanes mentioning the PRs"
cd /srv/qubes-lab/runs/completion-20261212 || exit 1
ls -d RESUBMIT* 2>/dev/null | head -60
