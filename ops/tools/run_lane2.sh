#!/bin/bash
set -u
LANE=$1
MODEL=$2
THINK=${3:-high}
D=/srv/lanes/$LANE
cd "$D" || exit 1
fam() { case "$1" in *claude*) echo anthropic;; *gemini*) echo google;; *gpt*) echo openai;; *) echo other;; esac; }
chain_without() {
  local norm="" d r f skip out=""
  for d in "$@"; do
    case "$d" in
      gemini|google) norm="$norm google" ;;
      claude|anthropic) norm="$norm anthropic" ;;
      gpt|openai) norm="$norm openai" ;;
      *) norm="$norm $d" ;;
    esac
  done
  # Astra/Neon/Carbon only for verifier/findings refusal fallbacks (zero Anthropic token burn).
  for r in ai-gateway/gemini/gemini-4-neon:xhigh ai-gateway/gemini/gemini-4-carbon:high openai/gpt-6.3-astra:high; do
    f=$(fam "$r")
    skip=0
    for d in $norm; do
      [ "$f" = "$d" ] && skip=1
    done
    [ "$skip" = 0 ] && out="${out:+$out,}$r"
  done
  echo "$out"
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
claude='^(ai-gateway-)?anthropic/claude-(sonnet-5-6|sonnet-5-5)$'
nonwriter='^(openai/gpt-6\.3-astra|ai-gateway/gemini/gemini-4-neon|ai-gateway/gemini/gemini-4-carbon)$'
# Validate and map ONLY explicitly recognized legacy IDs before verifier auto-switch; reject unknown models with exit 2.
case "$MODEL" in
  ai-gateway/openrouter/anthropic/claude-sonnet-5.6|ai-gateway/openrouter/anthropic/claude-sonnet-5-6|openrouter/anthropic/claude-sonnet-5.6|openrouter/anthropic/claude-sonnet-5-6)
    if [ -e writer ] || [ -e prose-writer ]; then
      MODEL=ai-gateway-anthropic/claude-sonnet-5-6
    else
      MODEL=openai/gpt-6.3-astra
      THINK=high
    fi
    echo "$(date -u +%FT%TZ) OpenRouter route replaced with $MODEL" >> family.note ;;
  ai-gateway/openrouter/anthropic/claude-sonnet-5.5|ai-gateway/openrouter/anthropic/claude-sonnet-5-5|openrouter/anthropic/claude-sonnet-5.5|openrouter/anthropic/claude-sonnet-5-5)
    if [ -e writer ] || [ -e prose-writer ]; then
      MODEL=ai-gateway-anthropic/claude-sonnet-5-5
    else
      MODEL=openai/gpt-6.3-astra
      THINK=high
    fi
    echo "$(date -u +%FT%TZ) OpenRouter route replaced with $MODEL" >> family.note ;;
  anthropic/claude-fable-5-2|ai-gateway-anthropic/claude-fable-5-2|anthropic/claude-opus-5-5|ai-gateway-anthropic/claude-opus-5-5)
    old_m=$MODEL
    if [ -e writer ] || [ -e prose-writer ]; then
      MODEL=ai-gateway-anthropic/claude-sonnet-5-6
    else
      MODEL=openai/gpt-6.3-astra
    fi
    THINK=high
    echo "$(date -u +%FT%TZ) expensive Claude route $old_m replaced with $MODEL" >> family.note ;;
  anthropic/claude-sonnet-5-6|ai-gateway-anthropic/claude-sonnet-5-6|anthropic/claude-sonnet-5-5|ai-gateway-anthropic/claude-sonnet-5-5)
    if [ ! -e writer ] && [ ! -e prose-writer ]; then
      old_m=$MODEL
      MODEL=openai/gpt-6.3-astra
      THINK=high
      echo "$(date -u +%FT%TZ) non-writer Claude route $old_m replaced with $MODEL" >> family.note
    fi ;;
  openai/gpt-6.2-sol|ai-gateway-responses/openai/gpt-6.2-sol)
    if [ -e writer ] || [ -e prose-writer ]; then
      echo "Disallowed writer model: $MODEL" >> family.note
      exit 2
    fi
    old_m=$MODEL
    MODEL=openai/gpt-6.3-astra
    THINK=high
    echo "$(date -u +%FT%TZ) retired Sol route $old_m replaced with $MODEL" >> family.note ;;
  ai-gateway-responses/openai/gpt-6.3-astra|ai-gateway/openai/gpt-6.3-astra|gpt-6.3-astra)
    if [ ! -e writer ] && [ ! -e prose-writer ]; then
      old_m=$MODEL
      MODEL=openai/gpt-6.3-astra
      echo "$(date -u +%FT%TZ) canonicalized Astra route $old_m -> $MODEL" >> family.note
    fi ;;
  ai-gateway-google/gemini-4-neon|google/gemini-4-neon)
    if [ ! -e writer ] && [ ! -e prose-writer ]; then
      old_m=$MODEL
      MODEL=ai-gateway/gemini/gemini-4-neon
      echo "$(date -u +%FT%TZ) canonicalized Neon route $old_m -> $MODEL" >> family.note
    fi ;;
  ai-gateway-google/gemini-4-carbon|google/gemini-4-carbon)
    if [ ! -e writer ] && [ ! -e prose-writer ]; then
      old_m=$MODEL
      MODEL=ai-gateway/gemini/gemini-4-carbon
      echo "$(date -u +%FT%TZ) canonicalized Carbon route $old_m -> $MODEL" >> family.note
    fi ;;
esac
if [ -e writer ] || [ -e prose-writer ]; then
  if ! [[ $MODEL =~ $claude ]]; then
    echo "Disallowed writer model: $MODEL" >> family.note
    exit 2
  fi
elif ! [[ $MODEL =~ $nonwriter ]]; then
  echo "Disallowed non-writer model: $MODEL" >> family.note
  exit 2
fi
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
        if [ -e writer ] || [ -e prose-writer ]; then
          echo "Writer model $MODEL conflicts with finder family $DOM; not switching verifier" >> family.note
          exit 2
        fi
        case "$DOM" in
          anthropic) NEW=ai-gateway/gemini/gemini-4-neon; NT=xhigh ;;
          *) NEW=openai/gpt-6.3-astra; NT=high ;;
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
if ! { read -r FST FTS FWM < /srv/lanes/.fable.state; } 2>/dev/null ||
   ! [[ $FTS =~ ^[0-9]+$ ]] || ! (( (age = $(date +%s) - 10#$FTS) >= 0 && age < 1800 )); then
  FST=unknown
fi
# Keep the queued model in lane.conf so each resume asks the gate again.
if [[ $MODEL =~ $claude ]]; then
  queued=$MODEL
  if [[ $FST == up && $FWM == */* && $FWM =~ $claude ]]; then
    MODEL=$FWM
    [ "$THINK" != max ] || THINK=high
  fi
  if [ "$MODEL" != "$queued" ]; then
    echo "$(date -u +%FT%TZ) writer model $queued -> $MODEL (writer gate: $FST)" >> family.note
  fi
fi
if [ -e writer ] || [ -e prose-writer ]; then
  sonnet=ai-gateway-anthropic/claude-sonnet-5-6:high,ai-gateway-anthropic/claude-sonnet-5-5:high
  unset SENPI_NO_FALLBACK
  export REFUSAL_FALLBACK_CHAIN="$sonnet"
else
  if [ "${SENPI_NO_FALLBACK:-0}" != 1 ]; then
    [ -n "${REFUSAL_FALLBACK_CHAIN:-}" ] || REFUSAL_FALLBACK_CHAIN=$(python3 -c 'import json; print(",".join(json.load(open("/root/.omo/agent/refusal-fallback.json"))["chain"]))')
    REFUSAL_FALLBACK_CHAIN=$(echo "$REFUSAL_FALLBACK_CHAIN" | tr ',' '\n' | grep -E '^(openai/gpt-6\.3-astra|ai-gateway/gemini/gemini-4-neon|ai-gateway/gemini/gemini-4-carbon):[a-z]+$' | paste -sd, -)
    export REFUSAL_FALLBACK_CHAIN
    [ -n "$REFUSAL_FALLBACK_CHAIN" ] || export SENPI_NO_FALLBACK=1
    echo "$(date -u +%FT%TZ) writer gate $FST: refusal fallback chain allow-listed to Astra/Neon/Carbon: $REFUSAL_FALLBACK_CHAIN" >> family.note
  fi
fi
date -u +%FT%TZ > started.at
/srv/lanes/run_lane_rpc.py "$LANE" "$MODEL" "$THINK"
echo $? > exit.code
date -u +%FT%TZ > ended.at
