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
  # Direct Anthropic Sonnet 5.6 (no OpenRouter).
  for r in ai-gateway/gemini/gemini-4-neon:xhigh ai-gateway/gemini/gemini-4-carbon:high openai/gpt-6.3-astra:high openai/gpt-6.2-sol:high ai-gateway-anthropic/claude-sonnet-5-6:high; do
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
claude='^((ai-gateway-)?anthropic/|ai-gateway-bedrock/bedrock/(global\.)?anthropic\.)?claude-(sonnet-5-6|sonnet-5-5|opus-5-5|fable-5-2)$'
# Never allow cached OpenRouter routes (even on unmarked resumed lanes when gate state is unknown).
case "$MODEL" in
  *openrouter*claude-sonnet-5.6*|*openrouter*claude-sonnet-5-6*)
    echo "$(date -u +%FT%TZ) OpenRouter route $MODEL replaced with ai-gateway-anthropic/claude-sonnet-5-6" >> family.note
    MODEL=ai-gateway-anthropic/claude-sonnet-5-6 ;;
  *openrouter*claude-sonnet-5.5*|*openrouter*claude-sonnet-5-5*)
    echo "$(date -u +%FT%TZ) OpenRouter route $MODEL replaced with ai-gateway-anthropic/claude-sonnet-5-5" >> family.note
    MODEL=ai-gateway-anthropic/claude-sonnet-5-5 ;;
  *openrouter*)
    echo "Disallowed OpenRouter model: $MODEL" >> family.note
    exit 2 ;;
esac
# Keep the queued model in lane.conf so each resume asks the gate again.
if [[ $MODEL =~ $claude || ( ! -e writer && ! -e prose-writer && $MODEL == *claude* ) ]]; then
  queued=$MODEL
  if [[ $FST == down && -e prose-writer ]]; then
    MODEL=openai/gpt-6.3-astra
    THINK=high
  elif [[ $FST == up && $FWM == */* && $FWM =~ $claude &&
          ( $MODEL == *claude-fable* || $MODEL == *claude-opus-5-5* || ( $MODEL == *claude-sonnet-5-* && $FWM == *claude-sonnet-5-* ) ) ]]; then
    MODEL=$FWM
    [ "$THINK" != max ] || THINK=high
  elif [[ $FST == up && $FWM == */* && $FWM =~ $claude ]]; then
    MODEL=$FWM
  fi
  if [ "$MODEL" != "$queued" ]; then
    echo "$(date -u +%FT%TZ) writer model $queued -> $MODEL (writer gate: $FST)" >> family.note
  fi
fi
if [ -e writer ] || [ -e prose-writer ]; then
  sonnet=ai-gateway-anthropic/claude-sonnet-5-6:high,ai-gateway-anthropic/claude-sonnet-5-5:high
  gpt=openai/gpt-6.3-astra:high,ai-gateway-responses/openai/gpt-6.3-astra:high,openai/gpt-6.2-sol:high,ai-gateway-responses/openai/gpt-6.2-sol:high
  unset SENPI_NO_FALLBACK
  if [[ $MODEL =~ $claude ]]; then
    if [ -e prose-writer ]; then
      export REFUSAL_FALLBACK_CHAIN="$sonnet,$gpt"
    else
      export REFUSAL_FALLBACK_CHAIN="$sonnet"
    fi
  elif [[ -e prose-writer && $MODEL =~ ^((ai-gateway-responses/)?openai/)?gpt-(6\.3-astra|6\.2-sol)$ ]]; then
    export REFUSAL_FALLBACK_CHAIN="$gpt"
  else
    echo "Disallowed writer model: $MODEL" >> family.note
    exit 2
  fi
elif [[ ${SENPI_NO_FALLBACK:-0} != 1 && ( $FST == down || ( $FST == up && $FWM != *fable* ) ) ]]; then
  [ -n "${REFUSAL_FALLBACK_CHAIN:-}" ] || REFUSAL_FALLBACK_CHAIN=$(python3 -c 'import json; print(",".join(json.load(open("/root/.omo/agent/refusal-fallback.json"))["chain"]))')
  omit=fable
  [ "$FST" != down ] || omit=claude
  REFUSAL_FALLBACK_CHAIN=$(echo "$REFUSAL_FALLBACK_CHAIN" | tr ',' '\n' | grep -v "$omit" | paste -sd, -)
  export REFUSAL_FALLBACK_CHAIN
  [ -n "$REFUSAL_FALLBACK_CHAIN" ] || export SENPI_NO_FALLBACK=1
  echo "$(date -u +%FT%TZ) writer gate $FST: refusal fallback chain without $omit: $REFUSAL_FALLBACK_CHAIN" >> family.note
fi
if [ -n "${REFUSAL_FALLBACK_CHAIN:-}" ] && [[ $REFUSAL_FALLBACK_CHAIN == *openrouter* ]]; then
  REFUSAL_FALLBACK_CHAIN=$(echo "$REFUSAL_FALLBACK_CHAIN" | tr ',' '\n' | grep -vi 'openrouter' | paste -sd, -)
  export REFUSAL_FALLBACK_CHAIN
  [ -n "$REFUSAL_FALLBACK_CHAIN" ] || export SENPI_NO_FALLBACK=1
  echo "$(date -u +%FT%TZ) stripped OpenRouter rungs from inherited REFUSAL_FALLBACK_CHAIN" >> family.note
fi
date -u +%FT%TZ > started.at
/srv/lanes/run_lane_rpc.py "$LANE" "$MODEL" "$THINK"
echo $? > exit.code
date -u +%FT%TZ > ended.at
