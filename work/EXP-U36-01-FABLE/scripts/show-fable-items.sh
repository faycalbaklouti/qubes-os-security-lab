#!/bin/bash
R=/srv/qubes-lab/runs/completion-20261212
cd $R/JUDGE-QUEUE
ls items | grep -E "EXP-U(32|46|36|4[0-9]|3[0-9])" | head -40
for f in items/EXP-U46-FABLE*.json items/EXP-U32-11407-FABLE*.json; do echo "=== $f"; cat "$f"; echo; done
for f in done/EXP-U46-FABLE-PR.md done/EXP-U32-11407-FABLE.md; do echo "=== $f"; head -c 3500 "$f"; echo; done
ls -d $R/EXP-U46* $R/EXP-U32* 2>/dev/null
