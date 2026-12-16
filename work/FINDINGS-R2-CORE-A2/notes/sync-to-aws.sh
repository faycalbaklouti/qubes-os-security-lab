#!/bin/bash
L=/srv/lanes/FINDINGS-R2-CORE-A2
R=/srv/qubes-lab/runs/completion-20261212
LOG=$L/notes/sync-to-aws.log
end=$(( $(date +%s) + 12*3600 ))
while [ "$(date +%s)" -lt "$end" ]; do
  if timeout 25 ssh -o BatchMode=yes -o ConnectTimeout=15 aws "mkdir -p $R/FINDINGS-R2-CORE-A2 $R/COUNCIL/FINDINGS-R2-CORE-A2" >>"$LOG" 2>&1; then
    rsync -a --timeout=120 --exclude tracker --exclude stage --exclude 'render/*/page.html' --exclude 'render/*/tiles' \
      "$L/" aws:"$R/FINDINGS-R2-CORE-A2/" >>"$LOG" 2>&1 \
    && rsync -a --timeout=120 /srv/lanes/council/FINDINGS-R2-CORE-A2/ aws:"$R/COUNCIL/FINDINGS-R2-CORE-A2/" >>"$LOG" 2>&1 \
    && timeout 25 ssh -o BatchMode=yes aws "cd $R/FINDINGS-R2-CORE-A2 && sha256sum docs.patch docs-pages.patch && cat STATUS" >>"$LOG" 2>&1 \
    && { echo "SYNCED $(date -u +%FT%TZ)" >>"$LOG"; exit 0; }
  fi
  echo "retry $(date -u +%FT%TZ)" >>"$LOG"
  sleep 120
done
echo "GAVE UP $(date -u +%FT%TZ)" >>"$LOG"
exit 1
