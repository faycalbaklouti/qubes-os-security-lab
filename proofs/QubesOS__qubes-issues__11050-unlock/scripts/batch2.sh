#!/bin/bash
# QubesOS/qubes-issues#11050 unlock test, second batch: quick-unlock runs with the stock session, then every scenario with xss-lock stopped
cd /srv/e2e/t11050/run
LOG=batch.log
run() {
  for r in "$@"; do
    cfg=${r%%:*}; rest=${r#*:}; sc=${rest%%:*}; rep=${rest#*:}
    echo "BATCH_RUN $cfg-$sc$rep start $(date -u +%T)" >> $LOG
    timeout 900 python3 drive.py run "$cfg" "$sc" "$rep" >> $LOG 2>&1
    echo "BATCH_RC $cfg-$sc$rep rc=$? $(date -u +%T)" >> $LOG
  done
}
run stock:s:1 stock:q:1 stock:s:2 stock:q:2 stock:s:3 stock:q:3
off=$(timeout 60 ssh -F /srv/e2e/t11050/vm/ssh_config t11050-dom0 /root/t11050/h xsslock-off 2>&1 | tr '\n' ' ')
echo "BATCH_XSSLOCK_OFF $off $(date -u +%T)" >> $LOG
run noxss:s:1 noxss:q:1 noxss:a:1 noxss:d:1 noxss:c:1 noxss:b:1 \
    noxss:s:2 noxss:q:2 noxss:a:2 noxss:d:2 noxss:c:2 noxss:b:2 \
    noxss:s:3 noxss:q:3 noxss:a:3 noxss:d:3 noxss:c:3 noxss:b:3
echo "BATCH2_DONE $(date -u +%T)" >> $LOG
