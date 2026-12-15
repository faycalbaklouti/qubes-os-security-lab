set -u
cd /root/e2e/REBASE-1006
L=logs/recovery.log
log(){ echo "[$(date -u +%H:%M:%S)] $*" | tee -a $L; }
bash -n run3.sh || { log "run3.sh syntax error"; exit 1; }
log "run3.sh sha256 $(sha256sum run3.sh | cut -c1-16)"
mkdir -p logs3
setsid nohup flock -w 900 /root/e2e/LOCK bash /root/e2e/REBASE-1006/run3.sh </dev/null > logs3/run3.log 2>&1 &
echo $! > run3.pid
sleep 2
RUN=$(pgrep -f '^bash /root/e2e/REBASE-1006/run.sh$')
log "frozen run 1: $(ps -o pid=,stat=,args= -p $RUN)"
kill -KILL $RUN && log "run 1 bash $RUN killed with SIGKILL (no EXIT trap); its flock releases the lock"
echo "$(date -u +%FT%TZ) REBASE-1006 run 1 ended (frozen after the 09:59 recovery, then SIGKILL); run 3 takes the lock and restores at its end" >> /root/e2e/SWAP.log
sleep 6
log "lock now: $(fuser -v /root/e2e/LOCK 2>&1 | tail -n +2 | awk '{print $NF":"$(NF-2)}' | tr '\n' ' ')"
head -6 logs3/run3.log
