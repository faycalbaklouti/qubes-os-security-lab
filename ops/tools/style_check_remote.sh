#!/bin/bash
# This machine has no spaCy (Python 3.14), so its style check skipped the linguistic detectors on every post. Run the
# same check on aws2, whose venv-style has spaCy and the same denylist. The file is the last argument, or "-" for stdin.
set -u
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
args=("$@")
n=${#args[@]}
f=${args[$((n - 1))]}
tmp=""
if [ "$f" = - ]; then
  tmp=$(mktemp /home/user/sec/style-check-stdin.XXXXXX)
  cat > "$tmp"
  f=$tmp
fi
remote=/tmp/style-check-$$-$(basename "$f")
if ! scp -q "${SSHO[@]}" "$f" "aws2:$remote"; then
  [ -n "$tmp" ] && rm -f "$tmp"
  echo "FAIL style-check: could not copy the text to aws2"
  exit 3
fi
[ -n "$tmp" ] && rm -f "$tmp"
args[$((n - 1))]=$remote
ssh "${SSHO[@]}" aws2 "/root/.omo/agent/skills/qubes-description-quality/tools/style-check $(printf '%q ' "${args[@]}"); rc=\$?; rm -f $remote; exit \$rc"
