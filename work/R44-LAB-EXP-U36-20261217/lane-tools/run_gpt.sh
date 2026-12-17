#!/bin/bash
set -u
T=${1:?usage: run_gpt.sh <try dir under /srv/gpt-oneshot/R44-LAB-EXP-U36> <input file>}
IN=${2:?input file}
D=/srv/gpt-oneshot/R44-LAB-EXP-U36/$T
OMO=/root/.omo/binary-runtime/5.1.107/omo
mkdir -p "$D/work"
cp "$IN" "$D/gpt-input.md"
PROMPT="Read $D/gpt-input.md and follow it exactly."
CMD=("$OMO" --mode json -p --no-extensions --no-context-files --no-skills --no-prompt-templates --tools read --no-model-fallback --model openai/gpt-6.3-astra --thinking high "$PROMPT")
{
    echo "cwd: $D/work"
    printf '%q ' "${CMD[@]}"
    echo
} > "$D/command.txt"
cd "$D/work" || exit 1
date -u +%FT%TZ > "$D/started.at"
"${CMD[@]}" > "$D/events.jsonl" 2> "$D/stderr.txt" < /dev/null
echo "rc=$?" > "$D/exit.code"
date -u +%FT%TZ > "$D/ended.at"
cat "$D/exit.code"
