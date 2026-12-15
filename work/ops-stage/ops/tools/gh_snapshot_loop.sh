#!/bin/bash
L=/home/user/sec/ledger
D=/home/user/sec/tmp-snap
while true; do
  sleep 3600
  rm -rf "$D"
  if timeout 2400 python3 "$L/gh_snapshot.py" "$D" > "$L/gh-snapshot.log" 2>&1 \
    && tar cf - -C "$D" . | timeout 600 ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws \
      'S=/srv/qubes-lab/runs/completion-20261212/GITHUB-SNAPSHOT; rm -rf $S.new && mkdir -p $S.new && tar xf - -C $S.new && rm -rf $S.old && { [ -d $S ] && mv $S $S.old || true; } && mv $S.new $S && rm -rf $S.old'; then
    :
  else
    echo "SNAPSHOT-FAIL $(date -u +%H:%MZ) $(tail -n 1 "$L/gh-snapshot.log")"
  fi
  rm -rf "$D"
done
