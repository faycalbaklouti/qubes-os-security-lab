set -u
L=/root/e2e/REBASE-1006/logs/recovery.log
log(){ echo "[$(date -u +%H:%M:%S)] $*" | tee -a $L; }
log "recovery step 2 on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
RUN=$(pgrep -f '^bash /root/e2e/REBASE-1006/run.sh$')
log "run.sh bash pid: $RUN"
[ -n "$RUN" ] && kill -STOP $RUN && log "run.sh frozen with SIGSTOP (its EXIT trap cannot run; the lock stays held): $(ps -o pid=,stat= -p $RUN)"
log "leftover dmsetup processes: [$(pgrep -a dmsetup | tr '\n' ';')]"
P=qubes_dom0-vm--pool-tpool
log "$P before: $(dmsetup info -c --noheadings --separator ' ' -o attr,open $P); status: $(dmsetup status $P)"
timeout 60 dmsetup resume $P; log "dmsetup resume $P rc=$?; now: $(dmsetup info -c --noheadings --separator ' ' -o attr,open $P)"
for i in $(seq 1 36); do
  sleep 5
  n=$(pgrep -c '^lvm$' || true)
  log "after $((i*5)) s: lvm processes=$n [$(ps -eo pid,stat,wchan:24,comm | awk '$4=="lvm"{print $1":"$2":"$3}' | tr '\n' ' ')] qubesd=$(systemctl is-active qubesd) rpm=$(ps -o stat= -p 60966 2>/dev/null || echo exited)"
  [ "$n" = 0 ] && [ "$(systemctl is-active qubesd)" = active ] && break
done
log "suspended dm devices now: [$(dmsetup info -c --noheadings --separator ' ' -o name,attr,open | awk '$2 ~ /s/' | tr '\n' ';')]"
log "qubesd: $(systemctl show -p ActiveState,StatusText qubesd | tr '\n' ' ')"
log "e2e-rebase-1006 m1-m4 volumes: $(timeout 60 lvs --noheadings -o lv_name qubes_dom0 2>&1 | grep -E 'e2e-rebase-1006-m[1-4]-private($|-snap)' | tr -s ' ' | tr '\n' ' ')"
