#!/bin/bash
# EXP-U32 (runs on the lab host): insert each card into the u32 lab's SD slot in turn and record what dom0 does.
# Usage: cardseq.sh <card.img>...   (env SETTLE_TIMEOUT/SETTLE_EXTRA are passed to the dom0 observer)
set -u
B=/srv/e2e/u32
DB=/root/completion-20261212/EXP-U32/bin
shot() {
  $B/bin/qmpc.py "{\"execute\":\"screendump\",\"arguments\":{\"filename\":\"$B/shots/$1.ppm\"}}" >/dev/null &&
    ffmpeg -loglevel error -y -i "$B/shots/$1.ppm" "$B/shots/$1.png" && rm -f "$B/shots/$1.ppm" &&
    echo "screenshot $B/shots/$1.png"
}
echo "SEQ_START $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) cards=$*"
for card in "$@"; do
  tag="$(date -u +%H%M)-${card%.img}"
  echo "SEQ_STEP $tag arm $(date -u +%FT%TZ)"
  timeout 300 $B/bin/d0.sh "$DB/u32-arm.sh $tag"
  echo "SEQ_STEP $tag insert $(date -u +%FT%TZ) sha256=$(sha256sum < "$B/cards/$card" | cut -c1-16)"
  $B/bin/qmpc.py "{\"execute\":\"blockdev-change-medium\",\"arguments\":{\"id\":\"sdcard0\",\"filename\":\"$B/cards/$card\",\"format\":\"raw\"}}"
  sleep 30
  shot "$tag-a-inserted-30s"
  echo "SEQ_STEP $tag observe $(date -u +%FT%TZ)"
  timeout 1800 $B/bin/d0.sh "SETTLE_TIMEOUT=${SETTLE_TIMEOUT:-180} SETTLE_EXTRA=${SETTLE_EXTRA:-20} $DB/u32-observe.sh $tag"
  shot "$tag-b-observed"
  echo "SEQ_STEP $tag remove $(date -u +%FT%TZ)"
  $B/bin/qmpc.py '{"execute":"blockdev-remove-medium","arguments":{"id":"sdcard0"}}'
  sleep 30
  timeout 300 $B/bin/d0.sh "$DB/u32-removed.sh $tag"
done
echo "SEQ_DONE $(date -u +%FT%TZ)"
