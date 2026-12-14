#!/bin/bash
set -u
LANE=$1
MODEL=$2
THINK=${3:-high}
D=/srv/lanes/$LANE
cd "$D" || exit 1
fam() { case "$1" in *claude*) echo anthropic;; *gemini*) echo google;; *gpt*) echo openai;; *) echo other;; esac; }
case "$LANE" in
  *-ver|*-XFAM)
    case "$LANE" in *-ver) BASE=${LANE%-ver} ;; *) BASE=${LANE%-XFAM} ;; esac
    FINDER=/srv/lanes/$BASE/out.jsonl
    if [ -f "$FINDER" ]; then
      DOM=$(cat "$FINDER" /srv/lanes/$BASE/attempt-*/out.jsonl 2>/dev/null | grep -o '"model":"[^"]*"' | cut -d'"' -f4 | while read -r m; do fam "$m"; done | sort | uniq -c | sort -rn | awk 'NR==1{print $2}')
      [ -s exclude_family ] && DOM=$(head -n1 exclude_family)
      if [ -n "$DOM" ]; then
        CHAIN=""
        for r in ai-gateway/gemini/gemini-4-neon:xhigh ai-gateway/gemini/gemini-4-carbon:high anthropic/claude-opus-5-5:max anthropic/claude-fable-5-2:max openai/gpt-6.3-astra:max; do
          [ "$(fam "$r")" = "$DOM" ] || CHAIN="${CHAIN:+$CHAIN,}$r"
        done
        export REFUSAL_FALLBACK_CHAIN=$CHAIN
        echo "$(date -u +%FT%TZ) refusal fallback chain without $DOM (finder $BASE ran mostly on $DOM): $CHAIN" >> family.note
      fi
      if [ "$LANE" != "${LANE%-ver}" ] && [ -n "$DOM" ] && [ "$(fam "$MODEL")" = "$DOM" ]; then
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
if [ -e writer ]; then
  export REFUSAL_FALLBACK_CHAIN=anthropic/claude-opus-5-5:max,anthropic/claude-fable-5-2:max,openai/gpt-6.3-astra:max
fi
date -u +%FT%TZ > started.at
/srv/lanes/run_lane_rpc.py "$LANE" "$MODEL" "$THINK"
echo $? > exit.code
date -u +%FT%TZ > ended.at
