#!/bin/sh
cd /srv/qubes-lab/tracker || exit 1
echo "== tracker HEAD $(git log -1 --format='%H %cI')"
echo "== submissions.md rows"
grep -n -E 'qubes-core-admin(/pull/|#)(1014|1015|1016|1017|1018)([^0-9]|$)' docs/submissions.md | cut -c1-700
for n in 1014 1015 1016 1017 1018; do
  d=proofs/QubesOS__qubes-core-admin__$n
  echo; echo "################ $d"
  ls -la $d 2>/dev/null | grep -v '^total'
  echo "--- last commit touching it: $(git log -1 --format='%h %cI %s' -- $d)"
  echo "--- README.md"
  cat $d/README.md 2>/dev/null | cut -c1-1500
done
