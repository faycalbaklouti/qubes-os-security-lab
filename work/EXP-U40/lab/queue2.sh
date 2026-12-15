#!/bin/bash
D=/root/completion-20261212/EXP-U40
for t in "$@"; do
  if ! qvm-check -q "$t" 2>/dev/null || grep -q "== $t begin" $D/install-templates.log; then
    until grep -q "== $t rc=[0-9]* end" $D/install-templates.log; do sleep 30; done
  fi
  $D/pipeline.sh "$t"
done
