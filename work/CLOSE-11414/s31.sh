#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
cd $R || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) now=$(date -u +%FT%TZ)"
sha256sum CLOSE-11414/comment-11414.md CLOSE-11414/comment-1033.md CLOSE-11414/tracker-note.md CLOSE-11414/tracker-note.patch CLOSE-11414/page-after-edit.md CLOSE-11414/SUMMARY.md CLOSE-11414/queue-item.json
for n in 1 2 3 4 5 6 7 8 9; do
  d=COUNCIL/CLOSE-11414/round-$n
  if [ -s $d/SUMMARY.md ] && [ -s $d/RESPONSES.md ] && [ -s $d/PROMPT.md ]; then echo "round-$n complete: $(grep -h '^RESULT' $d/SUMMARY.md)"; else echo "round-$n INCOMPLETE"; fi
done
echo "--- artifacts the last rounds judged"
sha256sum COUNCIL/CLOSE-11414/round-5/inputs/comment-11414.md COUNCIL/CLOSE-11414/round-6/inputs/comment-1033.md COUNCIL/CLOSE-11414/round-9/inputs/tracker-note.md COUNCIL/CLOSE-11414/round-9/inputs/tracker-note.patch COUNCIL/CLOSE-11414/round-9/inputs/page-after-edit.md
echo "--- council folders"; ls COUNCIL/CLOSE-11414
echo "--- lane dir"; ls CLOSE-11414 | tr '\n' ' '; echo
echo "--- queue"; ls -la JUDGE-QUEUE/items/CLOSE-11414.json JUDGE-QUEUE/claimed/CLOSE-11414 JUDGE-QUEUE/done/CLOSE-11414.md JUDGE-QUEUE/held/CLOSE-11414.md 2>&1 | cut -c1-160
echo "--- STATUS"; cat CLOSE-11414/STATUS 2>/dev/null || echo "(none yet)"
