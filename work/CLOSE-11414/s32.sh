#!/bin/sh
R=/srv/qubes-lab/runs/completion-20261212
Q=$R/JUDGE-QUEUE
if [ -e $Q/items/CLOSE-11414.json ]; then echo "item already exists, not replaced"; else
  cp $R/CLOSE-11414/queue-item.json $Q/items/.CLOSE-11414.json.tmp && mv $Q/items/.CLOSE-11414.json.tmp $Q/items/CLOSE-11414.json && echo "item placed at $(date -u +%FT%TZ)"
fi
ls -la $Q/items/CLOSE-11414.json
sha256sum $Q/items/CLOSE-11414.json $R/CLOSE-11414/queue-item.json
python3 $R/CLOSE-11414/check_queue_item.py
echo "--- claimed, done or held yet?"; ls -d $Q/claimed/CLOSE-11414 $Q/done/CLOSE-11414.md $Q/held/CLOSE-11414.md 2>&1 | cut -c1-140
