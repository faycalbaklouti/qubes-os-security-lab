#!/bin/sh
cd /srv/lanes/CLOSE-11414 || exit 1
SC=/root/.omo/agent/skills/qubes-description-quality/tools/style-check
T=faycalbaklouti/qubes-os-security-lab
mkdir -p style-check
run() {
  out=$1; shift; shown=$1; shift; file=$1; shift
  {
    echo "\$ style-check $* $shown"
    echo "# sha256 $(sha256sum "$file" | cut -d' ' -f1), $(date -u +%FT%TZ)"
    "$SC" "$@" "$file" 2>&1
    echo "exit=$?"
  } > "style-check/$out"
  echo "===== style-check/$out"; cat "style-check/$out"
}
run page-before-edit.txt "<the proof page as published, tracker f54a159>" tracker-work/a/proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md --kind issue --repo $T --no-linguistics
run page-before-edit-default.txt "<the proof page as published, tracker f54a159>" tracker-work/a/proofs/QubesOS__qubes-core-admin__backup-restore-default-dispvm/README.md --kind issue --repo $T
run page-after-edit.txt page-after-edit.md page-after-edit.md --kind issue --repo $T --no-linguistics
run page-after-edit-default.txt page-after-edit.md page-after-edit.md --kind issue --repo $T
run tracker-insert.txt scratch/tracker-insert.md scratch/tracker-insert.md --kind issue --repo $T --all-linguistics
run tracker-insert-plain.txt scratch/tracker-insert-plain.md scratch/tracker-insert-plain.md --kind issue --repo $T --all-linguistics
run tracker-row.txt scratch/tracker-row.md scratch/tracker-row.md --kind comment --repo $T --all-linguistics
run tracker-row-plain.txt scratch/tracker-row-plain.md scratch/tracker-row-plain.md --kind comment --repo $T --all-linguistics
run commit-msg.txt scratch/commit-msg.txt scratch/commit-msg.txt --kind commit-msg --repo $T
run commit-msg-row.txt scratch/commit-msg-row.txt scratch/commit-msg-row.txt --kind commit-msg --repo $T
run comment-11414.md.txt comment-11414.md comment-11414.md --kind comment --repo QubesOS/qubes-issues --all-linguistics
run comment-1033.md.txt comment-1033.md comment-1033.md --kind reply --repo QubesOS/qubes-core-admin --all-linguistics
run index-before-edit.txt "<proofs/README.md as published, tracker f54a159>" tracker-work/a/proofs/README.md --kind issue --repo $T --no-linguistics
run index-after-edit.txt "<proofs/README.md with the row replaced>" tracker-work/b/proofs/README.md --kind issue --repo $T --no-linguistics
