set -u
L=/root/e2e/REBASE-1006/logs/recovery.log
log(){ echo "[$(date -u +%H:%M:%S)] $*" | tee -a $L; }
log "recovery step 1 on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
log "suspended dm devices (all): $(dmsetup info -c --noheadings --separator ' ' -o name,attr,open | awk '$2 ~ /s/' | tr '\n' ';')"
log "inactive tables present: $(dmsetup info -c --noheadings --separator ' ' -o name,attr | awk '$2 ~ /I/' | tr '\n' ';')"
log "thin pool vm-pool attr: $(dmsetup info -c --noheadings --separator ' ' -o name,attr,open qubes_dom0-vm--pool-tpool)"
D=qubes_dom0-vm--e2e--rebase--1006--m1--private--snap
A=$(dmsetup info -c --noheadings --separator ' ' -o attr,open $D)
log "$D before: $A; table: $(dmsetup table $D)"
case "$A" in
  "L-sw 0") log "resuming $D (suspended, no inactive table, not open)"; timeout 30 dmsetup resume $D; log "dmsetup resume rc=$?; now: $(dmsetup info -c --noheadings --separator ' ' -o attr,open $D)";;
  *) log "not resuming $D: state is not 'L-sw 0'";;
esac
for i in 1 2 3 4 5 6; do sleep 5; log "after $((i*5)) s: lvm processes: $(ps -eo pid,stat,wchan:24,args | grep '[l]vm ' | awk '{print $1":"$2":"$3":"$NF}' | tr '\n' ' ') qubesd=$(systemctl is-active qubesd)"; done
