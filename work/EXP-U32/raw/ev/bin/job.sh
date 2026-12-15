#!/bin/bash
# EXP-U32 dom0 job runner: long steps run as transient systemd units so they outlive the SSH session.
#   job.sh start NAME < script     job.sh status NAME     job.sh out NAME
set -u
J=/root/completion-20261212/EXP-U32/jobs
mkdir -p "$J"
cmd=${1:?start|status|out}; name=${2:?name}
case "$cmd" in
start)
    cat > "$J/$name.sh"
    rm -f "$J/$name.done" "$J/$name.out"
    systemd-run --quiet --collect --unit="u32job-$name" \
        --property=StandardOutput="file:$J/$name.out" --property=StandardError="file:$J/$name.out" \
        /bin/bash -c "bash '$J/$name.sh'; echo \$? > '$J/$name.done'"
    echo "started u32job-$name"
    ;;
status)
    if [ -e "$J/$name.done" ]; then echo "DONE rc=$(cat "$J/$name.done")"; else echo PENDING; fi
    ;;
out)
    cat "$J/$name.out"
    ;;
esac
