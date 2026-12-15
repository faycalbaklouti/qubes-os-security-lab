#!/bin/sh
cd /srv/qubes-lab/runs/completion-20261212 || exit 1
for d in L1-e2e-dom0 L2-e2e-gui L3-e2e-ipc L4-e2e-net L8-e2e-build-boot K1a-e2e-qubes-kits K1a-sub K2-e2e-apps K4-final B2B JQ5-B2B EXP-U2-sub EXP-U8-sub EXP-U13-ver EXP-U13 EXP-U2 EXP-U8 IF8; do
  echo "## $d"
  find "$d" -maxdepth 2 -type f \( -name '*.md' -o -name '*.json' -o -name 'STATUS' -o -name '*.conf' -o -name '*.txt' \) -size -400k 2>/dev/null | head -400 | xargs grep -l -i -E 'gemini-4|opus-5|fable-5|gpt-6|claude-(opus|fable)|google/gemini|anthropic/claude' 2>/dev/null | head -6
  find "$d" -maxdepth 2 -type f \( -name '*.md' -o -name '*.json' -o -name 'STATUS' \) -size -400k 2>/dev/null | head -400 | xargs grep -h -i -o -E '.{0,90}(gemini-4|opus-5|fable-5|gpt-6)[^ ]{0,30}.{0,60}' 2>/dev/null | head -4
done
