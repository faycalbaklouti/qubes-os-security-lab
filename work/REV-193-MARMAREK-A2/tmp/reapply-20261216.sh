#!/bin/bash
# Re-apply the 14:35Z-14:56Z hold-fix state (session 01a27f47) after the aws restore of 16:54Z.
set -euo pipefail
LD=/srv/lanes/REV-193-MARMAREK-A2
W=$LD/holdfix-icccm
R=/srv/qubes-lab/runs/completion-20261212
L=$R/REV-193-MARMAREK-A2
P4=proof-for-publish/QubesOS__qubes-gui-daemon__193-r4
TS=$(date -u +%Y%m%dT%H%M%SZ)
echo "TS=$TS"

# 1. keep the old local top-level copies, then align local top-level with the hold-fix versions
mkdir -p "$W/local-before-$TS"
cd "$LD"
for f in body-icccm.md reply-icccm.md DECISION.md FACTS-reply-icccm.md NOTES.md SUMMARY.md title.txt; do cp -p "$f" "$W/local-before-$TS/"; done
cp -p "$P4/README.md" "$W/local-before-$TS/README.md"
cp -p queue-items/REV-193-MARMAREK-A2-revision-icccm.json queue-items/REV-193-MARMAREK-A2-reply-icccm.json "$W/local-before-$TS/"
for f in body-icccm.md reply-icccm.md DECISION.md FACTS-reply-icccm.md NOTES.md SUMMARY.md title.txt PLAN-holdfix-icccm.md body-icccm-r2-input.md reply-icccm-r2-input.md council-plan-r1.log council-plan-r2.log council-plan-r3.log; do cp -p "$W/$f" "$LD/$f"; done
cp -p "$W/holdfix-context.md" "$LD/holdfix-icccm-context.md"
cp -p "$W/title.txt" "$LD/title-icccm.txt"
cp -p "$W/README.md" "$LD/$P4/README.md"
cp -p "$W/item-revision.json" "$LD/queue-items/REV-193-MARMAREK-A2-revision-icccm.json"
cp -p "$W/item-reply.json" "$LD/queue-items/REV-193-MARMAREK-A2-reply-icccm.json"
echo "local top-level aligned"

# 2. snapshot the restored items on aws, then put the lane dir and the council rounds back (no deletes)
ssh aws "cp -p $R/JUDGE-QUEUE/items/REV-193-MARMAREK-A2-revision-icccm.json $L/tmp-revision-item-as-restored-20261216T1654Z.json && cp -p $R/JUDGE-QUEUE/items/REV-193-MARMAREK-A2-reply-icccm.json $L/tmp-reply-item-as-restored-20261216T1654Z.json && echo snapshot ok"
rsync -rlpt --exclude='attempt-*' --exclude=out.jsonl --exclude=tmp --exclude='STATUS.prev-*' --exclude=STATUS --exclude=err.log --exclude=prompt.md --exclude=started.at --exclude=family.note --exclude=lane.conf --exclude=writer --exclude=queue-items "$LD/" "aws:$L/"
echo "lane dir synced"
for d in plan patch shape body reply holdfix; do
  rsync -rlpt "/srv/lanes/council/REV-193-MARMAREK-A2-icccm-$d/" "aws:$R/COUNCIL/REV-193-MARMAREK-A2-icccm-$d/"
done
echo "council synced"

# 3. the before-folder the hold-fix notes name (same content as holdfix-icccm/orig/, copied from aws at 14:39-14:40Z)
ssh aws "mkdir -p $L/holdfix-icccm-before-20261216T145244Z && cd $L/holdfix-icccm/orig && cp -p body-icccm.md reply-icccm.md DECISION.md FACTS-reply-icccm.md README.md $L/holdfix-icccm-before-20261216T145244Z/ && cp -p item-revision.json $L/holdfix-icccm-before-20261216T145244Z/REV-193-MARMAREK-A2-revision-icccm.json && cp -p item-reply.json $L/holdfix-icccm-before-20261216T145244Z/REV-193-MARMAREK-A2-reply-icccm.json && ls $L/holdfix-icccm-before-20261216T145244Z"

# 4. the two queue items, last so their mtime is the newest
scp -q "$W/item-revision.json" "aws:$R/JUDGE-QUEUE/items/REV-193-MARMAREK-A2-revision-icccm.json"
scp -q "$W/item-reply.json" "aws:$R/JUDGE-QUEUE/items/REV-193-MARMAREK-A2-reply-icccm.json"
echo "items re-applied"
echo REAPPLY-DONE
