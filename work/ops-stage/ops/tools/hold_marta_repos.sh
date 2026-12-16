REASON=${REASON:-"- Reason (orchestrator, 2026-12-15 ~21:3xZ): marmarta asked for rewrites by a person on QubesOS/qubes-manager#485, #487 and #488, and ben asked in the status room (17:18 UTC) that the user write the PR descriptions and commit messages for the repositories Marta maintains. The user is setting up a way to do that, so AI-written revisions and posts for qubes-manager, qubes-desktop-linux-manager and qubes-desktop-linux-menu wait for the user's decision. Release only on the user's word."}
cd /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE || exit 1
for f in items/*.json; do i=$(basename "$f" .json)
  # The user's answer (15 Dec, ~23:3xZ): "Goal is that marta can read things fine even if you generate them entirely";
  # the owed #485 rewrite is the one item that moves, and the pre-judge checks that she can read it.
  case "$i" in MARTA-485-READABLE*) continue;; esac
  t=$(jq -r '.target // .repo // empty' "$f" 2>/dev/null)
  case "$t" in *qubes-manager*|*qubes-desktop-linux-manager*|*qubes-desktop-linux-menu*) ;; *) continue;; esac
  ls done 2>/dev/null | grep -q "^$i\(\.\|$\)" && continue
  [ -e "held/$i.md" ] && continue
  printf '# %s: held\n\n%s\n' "$i" "$REASON" > "held/$i.md" && echo "HELD-MARTA-REPO $i -> $t"
done
