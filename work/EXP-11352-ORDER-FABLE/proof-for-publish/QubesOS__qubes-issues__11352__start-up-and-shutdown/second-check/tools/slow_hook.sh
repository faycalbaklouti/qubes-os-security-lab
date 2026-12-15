#!/bin/sh
LOG=/run/ver-slow-start.log
: > "$LOG"
for i in $(seq 1 24); do
    ts=$(date -u +%s.%3N)
    ipf=$(cat /proc/sys/net/ipv4/ip_forward 2>/dev/null || echo ?)
    tbls=$(nft list tables 2>/dev/null | tr '\n' ';' || echo ?)
    nws=$(systemctl is-active qubes-network.service 2>/dev/null || true)
    vifs=""
    for p in /sys/class/net/vif*; do
        [ -e "$p" ] || continue
        vn=$(basename "$p")
        rx=$(cat "$p/statistics/rx_packets" 2>/dev/null || echo 0)
        vifs="$vifs ${vn}:rx=${rx}"
    done
    echo "$ts ip_forward=$ipf net=$nws tables=[$tbls] vifs=[$vifs]" >> "$LOG"
    sleep 0.5
done
