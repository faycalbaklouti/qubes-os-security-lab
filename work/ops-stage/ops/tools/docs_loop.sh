#!/bin/bash
L=/home/user/sec/ledger
B=$L/briefs
R=/srv/qubes-lab/runs/completion-20261212
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
STATE=$L/docs_loop.state
touch "$STATE"
while true; do
  lanes=$( { cut -d' ' -f1 "$L/docs.queue"; cut -d' ' -f1 "$L/findings.queue" 2>/dev/null; grep -o 'DOCS-REFRESH-[0-9-]*' "$STATE"; } | sort -u | tr '\n' ' ')
  done_lanes=$(timeout 120 ssh -n "${SSHO[@]}" aws "for x in $lanes; do s=\$(head -c 4 $R/\$x/STATUS 2>/dev/null | tr A-Z a-z); [ \"\$s\" = done ] && [ ! -f $R/\$x/PUBLISHED.md ] && echo \$x; done" 2>/dev/null)
  for lane in $done_lanes; do
    grep -qx "failed $lane" "$STATE" && continue
    out=$(timeout 1800 python3 "$L/docs_publish.py" "$lane" 2>&1 | tail -n 1)
    echo "$out"
    # A checkout left dirty by another publisher (the lab-data mirror, 16 Dec 01:2xZ) is a collision, not a verdict on the lane: retry next pass.
    case "$out" in *"tracker checkout has uncommitted changes"*) ;; DOCS-PUBLISH-FAIL*) echo "failed $lane" >> "$STATE" ;; esac
  done
  last=$(grep '^refresh ' "$STATE" | tail -n 1 | cut -d' ' -f2)
  now=$(date -u +%s)
  rw_lanes=$(cut -d' ' -f1 "$L/docs.queue" | tr '\n' ' ')
  pending=$(timeout 120 ssh -n "${SSHO[@]}" aws "for x in $rw_lanes; do s=\$(head -c 4 $R/\$x/STATUS 2>/dev/null | tr A-Z a-z); [ \"\$s\" = done ] || echo \$x; done" 2>/dev/null | wc -w)
  if [ "$pending" -eq 0 ] && [ $(( now - ${last:-0} )) -ge 21600 ]; then
    lane="DOCS-REFRESH-$(date -u +%Y%m%d-%H%M)"
    since=$(date -u -d "@${last:-$(( now - 21600 ))}" +%Y-%m-%dT%H:%MZ)
    { cat "$B/REMOTE-LANE-HEADER.md"; sed -e "s/{LANE}/$lane/g" -e "s/{SINCE}/$since/g" "$B/DOCS-REFRESH.template.md"; } > "$B/$lane.remote.md"
    res=$(LANE_HOST=lanes4 WRITER_LANE=1 bash "$L/remote_lane.sh" "$lane" anthropic/claude-fable-5-2 max "$B/$lane.remote.md" "$B/DOCS-FABLE.template.md" 2>&1 | tail -n 1)
    echo "refresh $now $lane" >> "$STATE"
    echo "DOCS-REFRESH-STARTED $lane since $since: $res"
  fi
  sleep 300
done
