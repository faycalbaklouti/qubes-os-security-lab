#!/bin/bash
set -u
LANE=$1
MODEL=$2
THINK=${3:-high}
D=/srv/lanes/$LANE
cd "$D" || exit 1
fam() { case "$1" in *claude*) echo anthropic;; *gemini*) echo google;; *gpt*) echo openai;; *) echo other;; esac; }
case "$LANE" in
  *-ver)
    FINDER=/srv/lanes/${LANE%-ver}/out.jsonl
    if [ -f "$FINDER" ]; then
      DOM=$(grep -o '"model":"[^"]*"' "$FINDER" | cut -d'"' -f4 | while read -r m; do fam "$m"; done | sort | uniq -c | sort -rn | awk 'NR==1{print $2}')
      if [ -n "$DOM" ] && [ "$(fam "$MODEL")" = "$DOM" ]; then
        case "$DOM" in
          anthropic) NEW=ai-gateway/gemini/gemini-4-neon; NT=xhigh ;;
          *) NEW=anthropic/claude-opus-5-5; NT=max ;;
        esac
        echo "$(date -u +%FT%TZ) verifier model $MODEL switched to $NEW: finder ${LANE%-ver} ran mostly on $DOM (refusal fallback)" >> family.note
        MODEL=$NEW
        THINK=$NT
        echo "$MODEL $THINK" > lane.conf
      fi
    fi
    ;;
esac
date -u +%FT%TZ > started.at
/srv/lanes/run_lane_rpc.py "$LANE" "$MODEL" "$THINK"
echo $? > exit.code
date -u +%FT%TZ > ended.at
