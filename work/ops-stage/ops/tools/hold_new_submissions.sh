REASON=${REASON:-"- Reason (orchestrator, 2026-12-15 ~23:5xZ): the user paused new submissions: \"pause new work or submissions until that's done\" (PRs/issues), until all our open PRs meet the current standards. New PRs, new issues and mails that start a new thread wait; replies, comments and revisions of our open items continue. Release after that rework or on the user's word."}
cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE || exit 1
for f in items/*.json; do i=$(basename "$f" .json)
  k=$(jq -r '.kind // empty' "$f" 2>/dev/null)
  irt=$(jq -r '.in_reply_to // empty' "$f" 2>/dev/null)
  case "$k" in new-pr|new-issue) ;; mail) [ -n "$irt" ] && continue ;; *) continue ;; esac
  ls done 2>/dev/null | grep -q "^$i\(\.\|$\)" && continue
  [ -e "held/$i.md" ] && continue
  printf '# %s: held\n\n%s\n' "$i" "$REASON" > "held/$i.md" && echo "HELD-NEW-SUBMISSION $i ($k)"
done
