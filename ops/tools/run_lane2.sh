#!/bin/bash
set -u
LANE=$1
MODEL=$2
THINK=${3:-high}
D=/srv/lanes/$LANE
cd "$D" || exit 1
fam() { case "$1" in *claude*) echo anthropic;; *gemini*) echo google;; *gpt*) echo openai;; *) echo other;; esac; }
chain_without() {
  local c="" r
  for r in ai-gateway/gemini/gemini-4-neon:xhigh ai-gateway/gemini/gemini-4-carbon:high anthropic/claude-opus-5-5:max anthropic/claude-fable-5-1:max; do
    case " $* " in *" $(fam "$r") "*) ;; *) c="${c:+$c,}$r" ;; esac
  done
  echo "$c"
}
apply_chain_without() {
  local dom="$1" why="$2" c
  c=$(chain_without $dom)
  if [ -n "$c" ]; then
    export REFUSAL_FALLBACK_CHAIN="$c"
    echo "$(date -u +%FT%TZ) refusal fallback chain without $dom ($why): $REFUSAL_FALLBACK_CHAIN" >> family.note
  else
    export SENPI_NO_FALLBACK=1
    export REFUSAL_FALLBACK_CHAIN=""
    echo "$(date -u +%FT%TZ) refusal fallback disabled without $dom ($why): no non-excluded rung" >> family.note
  fi
}
case "$LANE" in
  *-ver|*-XFAM)
    case "$LANE" in *-ver) BASE=${LANE%-ver} ;; *) BASE=${LANE%-XFAM} ;; esac
    FINDER=/srv/lanes/$BASE/out.jsonl
    if [ -f "$FINDER" ]; then
      DOM=$(cat "$FINDER" /srv/lanes/$BASE/attempt-*/out.jsonl 2>/dev/null | grep -o '"model":"[^"]*"' | cut -d'"' -f4 | while read -r m; do fam "$m"; done | sort | uniq -c | sort -rn | awk 'NR==1{print $2}')
      [ -s exclude_family ] && DOM=$(head -n1 exclude_family)
      if [ -n "$DOM" ]; then
        apply_chain_without "$DOM" "finder $BASE ran mostly on $DOM"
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
  *)
    # a verification lane named after its own brief (EXP-U57 checks EXP-11369-SIDECHAN) names the finder's family here
    if [ -s exclude_family ]; then
      # One family per line: a finder that ran on two families (EXP-U36: Claude and Gemini) excludes both (17 Dec).
      DOM=$(grep -v '^[[:space:]]*$' exclude_family | paste -sd' ' -)
      apply_chain_without "$DOM" "exclude_family"
    fi
    ;;
esac
if [ -e writer ]; then
  # Only Claude writes what we submit (15 Dec), so a writer's refusal retries on the other Claude routes and never on
  # another family; an exhausted chain returns the session to its own model.
  unset SENPI_NO_FALLBACK
  export REFUSAL_FALLBACK_CHAIN=anthropic/claude-opus-5-5:max,ai-gateway-anthropic/claude-opus-5-5:max,anthropic/claude-fable-5-1:max,ai-gateway-anthropic/claude-fable-5-1:max
fi
# ledger/fable_gate.sh mirrors its state here ("up|down <epoch> <writer model>"); while no Fable model answers (either
# the gate is down or it fell back to claude-opus-5-5), a refusal must not hop to dead Fable (state older than 30 min is ignored).
read -r FST FTS FWM < /srv/lanes/.fable.state 2>/dev/null || true
if [ "${SENPI_NO_FALLBACK:-0}" != "1" ] && [ -n "${FST:-}" ] && { [ "$FST" = down ] || [ "${FWM#*fable}" = "$FWM" ]; } && [ $(( $(date +%s) - ${FTS:-0} )) -lt 1800 ]; then
  [ -n "${REFUSAL_FALLBACK_CHAIN:-}" ] || REFUSAL_FALLBACK_CHAIN=$(python3 -c 'import json; print(",".join(json.load(open("/root/.omo/agent/refusal-fallback.json"))["chain"]))')
  export REFUSAL_FALLBACK_CHAIN=$(echo "$REFUSAL_FALLBACK_CHAIN" | tr ',' '\n' | grep -v fable | paste -sd, -)
  echo "$(date -u +%FT%TZ) Fable unavailable at start (state=$FST writer=${FWM:--}): refusal fallback chain without it: $REFUSAL_FALLBACK_CHAIN" >> family.note
fi
# A lane queued on Fable starts on the writer model the gate last found answering: Fable 5.1, else Opus 5.5, while Fable 5.2
# access is constrained (user, 15 Dec); lane.conf keeps the queued model, so each resume asks the gate again.
case "$MODEL" in
  *claude-fable*)
    if [ "${FST:-}" = up ] && [ -n "${FWM:-}" ] && [ "${FWM:-}" != - ] && [ "$FWM" != "$MODEL" ] && [ $(( $(date +%s) - ${FTS:-0} )) -lt 1800 ]; then
      echo "$(date -u +%FT%TZ) writer model $MODEL -> $FWM (writer gate)" >> family.note
      MODEL=$FWM
    fi ;;
esac
date -u +%FT%TZ > started.at
/srv/lanes/run_lane_rpc.py "$LANE" "$MODEL" "$THINK"
echo $? > exit.code
date -u +%FT%TZ > ended.at
