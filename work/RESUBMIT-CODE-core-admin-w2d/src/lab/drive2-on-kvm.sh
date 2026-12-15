#!/bin/bash
set -u
W=/srv/e2e/w2d
LOGS=/root/e2e/w2d/logs
echo $$ > $W/drive.pid
dom0() {
    local t=$1
    shift
    timeout -k 5 "$t" $W/dom0-ssh.sh "$@"
}
say() { echo "$(date -u +%FT%TZ) $*"; }
sync_logs() {
    mkdir -p $W/lablogs
    dom0 120 "tar cf - -C $LOGS ." | tar xf - -C $W/lablogs 2> /dev/null && say "logs copied" || say "log copy incomplete"
}
name=$1
script=$2
max=$3
for i in 1 2 3 4 5 6; do
    dom0 30 test -f $LOGS/$name.nohup
    rc=$?
    [ $rc = 0 ] && break
    [ $rc = 1 ] && dom0 60 bash /root/e2e/w2d/detach.sh "$name" "$script" > /dev/null
    sleep 6
done
say "started $script"
t0=$(date +%s)
while [ $(($(date +%s) - t0)) -lt "$max" ]; do
    st=$(dom0 45 "if test -f $LOGS/$name.done; then echo STEP-DONE; else ls -t $LOGS | head -1; fi" 2> /dev/null | tail -1)
    if [ "$st" = STEP-DONE ]; then
        sync_logs
        say "done $name"
        say DRIVE-DONE
        rm -f $W/drive.pid
        exit 0
    fi
    say "waiting for $name, newest log: ${st:-no answer}"
    [ $((($(date +%s) - t0) % 600)) -lt 50 ] && sync_logs
    sleep 45
done
sync_logs
say "TIMEOUT waiting for $name"
say DRIVE-DONE
rm -f $W/drive.pid
