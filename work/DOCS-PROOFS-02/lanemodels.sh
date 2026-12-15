#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212 || exit 1
for d in L1-e2e-dom0 L2-e2e-gui L3-e2e-ipc L4-e2e-net L5-e2e-whonix L5b L8-e2e-build-boot K1a-e2e-qubes-kits K1a-sub K2-e2e-apps K4-final JQ5-B2B B2B EXP-U2 EXP-U2-sub EXP-U8 EXP-U8-sub EXP-U13 EXP-U13-ver IF4 IF8; do
  if [ -d "$d" ]; then
    echo "## $d: $(ls $d | head -14 | tr '\n' ' ')"
    grep -l -i -E 'claude|opus|fable|gemini|gpt-|model' $d/*.md $d/*.json $d/*.txt $d/*.conf 2>/dev/null | head -5
    grep -h -i -o -E '(model|Model record|models used)[^|]{0,160}' $d/SUMMARY.md 2>/dev/null | head -4
  else
    echo "## $d: MISSING"
  fi
done
