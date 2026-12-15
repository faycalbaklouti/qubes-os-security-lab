#!/bin/bash
timeout 50 /srv/e2e/lab-u27v/d0 'date -u +%T; ps -eo pid,etimes,args | grep -E "call.sh|timeout [0-9]+ qvm-run" | grep -v grep | cut -c1-150; ls -la /root/completion-20261212/EXP-U27-ver/runs/f1-s3-patched/ | grep -E "pcap|probe|tcpdump"; xl list | cut -c1-80' < /dev/null; echo "rc=$?"
