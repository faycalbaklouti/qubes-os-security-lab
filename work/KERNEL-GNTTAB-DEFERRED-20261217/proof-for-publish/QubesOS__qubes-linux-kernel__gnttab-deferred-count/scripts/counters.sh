#!/bin/bash
# Runs inside caller as root.
# usage: counters.sh arm   (add kprobe counters for the two functions)
#        counters.sh show  (print WARN and call counts)
T=/sys/kernel/tracing
case "$1" in
arm)
    grep -q 'gnt/add_deferred' $T/kprobe_events 2>/dev/null || {
        echo 'p:gnt/add_deferred gnttab_add_deferred' >> $T/kprobe_events
        echo 'p:gnt/handle_deferred gnttab_handle_deferred' >> $T/kprobe_events
    }
    echo 1 > $T/events/gnt/enable
    echo 0 > $T/tracing_on
    ;;
show)
    echo "uname=$(uname -r) warn_count=$(cat /sys/kernel/warn_count) warn_limit=$(sysctl -n kernel.warn_limit)"
    echo "gnttab_WARN_lines=$(dmesg | grep -c 'WARNING:.*gnttab_handle_deferred') all_WARN_lines=$(dmesg | grep -c 'WARNING:')"
    grep -E 'add_deferred|handle_deferred' $T/kprobe_profile
    ;;
esac
