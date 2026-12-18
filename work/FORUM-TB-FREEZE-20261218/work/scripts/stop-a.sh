#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
n0=$(wc -l < logs/A-preload-p60.jsonl)
for i in $(seq 240); do n=$(wc -l < logs/A-preload-p60.jsonl); [ "$n" -gt "$n0" ] && break; sleep 1; done
pkill -INT -f 'tbf_run.py --mode preload --runs 30 --pause 60 --label A-preload-p60'
for i in $(seq 120); do pgrep -f 'label A-preload-p60' >/dev/null || break; sleep 1; done
for d in $(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3=="e2e-tbf-dvm" {print $1}'); do qvm-kill $d; done
sleep 5; qvm-features e2e-tbf-dvm preload-dispvm-max 0
qvm-ls --raw-data --fields name,class,state,template | grep -E 'DispVM'
wc -l logs/A-preload-p60.jsonl; tail -2 /root/e2e/SWAP.log
