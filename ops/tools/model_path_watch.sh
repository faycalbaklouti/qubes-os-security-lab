#!/bin/bash
SSHO=(-o BatchMode=yes -o ConnectTimeout=15 -o ControlMaster=no -o ControlPath=none)
PROBE='import json, glob, os, time
since = time.time() - 300
ok = silent = other = 0
for f in glob.glob("/srv/lanes/*/out.jsonl"):
    if os.path.getmtime(f) < since:
        continue
    with open(f, "rb") as fh:
        fh.seek(max(0, os.path.getsize(f) - 1500000))
        for line in fh:
            if b"message_end" not in line or b"assistant" not in line:
                continue
            try:
                m = json.loads(line).get("message") or {}
            except ValueError:
                continue
            if m.get("role") != "assistant" or (m.get("timestamp") or 0) / 1000 < since:
                continue
            em = m.get("errorMessage") or ""
            if m.get("stopReason") != "error":
                ok += 1
            elif "went silent" in em or "Connection error" in em:
                silent += 1
            else:
                other += 1
print(ok, silent, other)'
bad=0
while true; do
  read -r ok silent other < <(timeout 120 ssh -n "${SSHO[@]}" aws2 "python3 -c '$PROBE'" 2>/dev/null)
  if [ -n "$ok" ]; then
    if [ "$silent" -gt "$ok" ]; then
      bad=$((bad + 1))
      echo "MODELPATH-DEGRADED 5min ok=$ok stalled=$silent other=$other (degraded for $bad checks)"
    else
      [ "$bad" -gt 0 ] && echo "MODELPATH-RECOVERED 5min ok=$ok stalled=$silent other=$other"
      bad=0
    fi
  fi
  sleep 300
done
