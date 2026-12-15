#!/bin/bash
# usage: run-round.sh <round> <kind> <n> <artifact...>
round=$1; kind=$2; n=$3; shift 3
declare -A REPO=( [13]=BawdyAnarchist/quBSD [1]=Gizooyx/qubes-os-helper [5]=Kicksecure/open-link-confirmation [11]=Kicksecure/privleap [60]=Kicksecure/sdwdate [7]=Kicksecure/systemcheck )
declare -A DIR=( [13]=ISSUE-quBSD-13 [1]=ISSUE-qubes-os-helper-1 [5]=ISSUE-open-link-confirmation-5 [11]=ISSUE-privleap-11 [60]=ISSUE-sdwdate-60 [7]=ISSUE-systemcheck-7 )
d=/srv/lanes/RESUBMIT-ISSUES-other-1/out/${DIR[$n]}
log=/srv/lanes/RESUBMIT-ISSUES-other-1/out/logs/council-$n-r$round.log
mkdir -p /srv/lanes/RESUBMIT-ISSUES-other-1/out/logs
python3 /srv/lanes/council.py --item RESUBMIT-ISSUES-other-1-$n --round $round --kind $kind --repo ${REPO[$n]} --author anthropic/claude-opus-5-5 --context $d/FACTS.md --context $d/current-thread.md "$@" > $log 2>&1
rc=$?
line="COUNCIL-DONE n=$n round=$round rc=$rc $(grep -m1 -o 'COUNCIL-RESULT.*' $log | cut -c1-160)"
echo "$line"; echo "$line" >> /srv/lanes/RESUBMIT-ISSUES-other-1/out/logs/status.txt
