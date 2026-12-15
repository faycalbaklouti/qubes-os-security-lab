#!/bin/bash
cd /root/completion-20261212/EXP-U27-ver/runs/f1-s3-reverted2 || exit 1
date -u +%T; cat endA endB; cat tick.log
echo "--- fwlistwatch"; cut -c1-200 fwlistwatch.log
echo "--- qdbwatch"; cut -c1-200 qdbwatch.log
echo "--- nftwatch"; cut -c1-160 nftwatch.log | tail -n 5
echo "--- events"; cut -c1-160 events.log
echo "--- arrivals: $(wc -l < arrivals.log) lines, last: $(tail -n 1 arrivals.log | cut -c1-100)"
ls -la | grep -E "pcap|top-|vcpu|probe" | cut -c1-100
pgrep -af "qvm-run" | cut -c1-140
