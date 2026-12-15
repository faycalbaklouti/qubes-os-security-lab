#!/bin/bash
# usage: lock.sh take|release|status "<SWAP.log note>"
. /root/e2e/EXP-U57/u57lib.sh
pidf=$D/lock.pid
boot=$(cat /proc/sys/kernel/random/boot_id)
holder() {
    local b p
    read -r b p < "$pidf" 2>/dev/null || return 1
    [ "$b" = "$boot" ] && kill -0 "$p" 2>/dev/null && fuser /root/e2e/LOCK 2>/dev/null | grep -qw "$p" && echo "$p"
}
case $1 in
take)
    if p=$(holder); then
        echo "already held by pid $p on this boot"
        exit 0
    fi
    rm -f "$pidf"
    setsid flock /root/e2e/LOCK sh -c "echo $boot \$\$ > $pidf; exec sleep 14400" < /dev/null > /dev/null 2>&1 &
    for i in $(seq 600); do
        holder > /dev/null && break
        sleep 1
    done
    if ! p=$(holder); then
        echo "LOCK not acquired within 600 s"
        exit 1
    fi
    echo "$(date -u +%FT%TZ) EXP-U57 START: $2" >> /root/e2e/SWAP.log
    echo "LOCK held by pid $p"
    ;;
release)
    echo "$(date -u +%FT%TZ) EXP-U57 END: $2" >> /root/e2e/SWAP.log
    p=$(holder) && kill "$p" 2>/dev/null
    rm -f "$pidf"
    echo "LOCK released"
    ;;
status)
    fuser -v /root/e2e/LOCK 2>&1 | tail -n +2
    ;;
esac
