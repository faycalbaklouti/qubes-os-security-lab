#!/bin/bash
set -u
ROUND="$1"; shift
L=/srv/lanes/XEN-ROUTE-REVIEW-20261217/scratch
declare -A ITEM=( [mail-02]=EXP-U39-XEN-FABLE-mail-02-route [mail-08]=EXP-U39-XEN-FABLE-mail-08-route [mail-09]=EXP-U39-XEN-FABLE-mail-09-route [u56]=EXP-U56-F01-WRITER-A2-route )
declare -A ART=( [mail-02]="${ART_MAIL02:-aws:/srv/qubes-lab/runs/completion-20261212/EXP-U39-XEN-FABLE/mails/mail-02-msi-enable-breaks-msix.txt}" [mail-08]="${ART_MAIL08:-aws:/srv/qubes-lab/runs/completion-20261212/EXP-U39-XEN-FABLE/mails/mail-08-msix-desc-free-race.txt}" [mail-09]="${ART_MAIL09:-$L/mails/mail-09-msix-stale-entry.txt}" [u56]="${ART_U56:-aws:/srv/qubes-lab/runs/completion-20261212/EXP-U56-F01-WRITER-A2/planned/xen-fred-eretu-mail.txt}" )
echo "WORKING: XEN-ROUTE-REVIEW-20261217 - council round $ROUND for $*"
for k in "$@"; do
  ( python3 /srv/lanes/council.py --item "${ITEM[$k]}" --round "$ROUND" --kind mail --repo xen-project/xen \
      --author anthropic/claude-opus-5-5 --context "$L/ctx/route-context-$k.md" --context "$L/diffs/diff-$k-vs-last-prose-round.txt" \
      "${ART[$k]}" > "$L/logs/council-$k-r$ROUND.log" 2>&1; echo "EXIT $k $?" >> "$L/logs/council-$k-r$ROUND.log" ) &
done
wait
for k in "$@"; do echo "== $k"; tail -n 8 "$L/logs/council-$k-r$ROUND.log"; done
echo ROUTE-COUNCILS-DONE
