#!/bin/bash
# stop only this lane's own leftover check processes: an "lvs --noheadings -o lv_name" that waits on the VG lock,
# and the two shells of the check command that started it. Matched by exact command line, printed before signalling.
mine_lvs=$(ps -eo pid=,args= | awk '$2=="lvs" && $3=="--noheadings" && $4=="-o" && $5=="lv_name" && NF==5 {print $1}')
echo "lvs pids matched: [$mine_lvs]"
for p in $mine_lvs; do
  pp=$(ps -o ppid= -p $p | tr -d ' '); gp=$(ps -o ppid= -p $pp | tr -d ' ')
  echo "lvs $p parent $pp: $(ps -o args= -p $pp | cut -c1-90)"; echo "grandparent $gp: $(ps -o args= -p $gp | cut -c1-90)"
  case "$(ps -o args= -p $pp)" in *'out=$(qvm-ls --raw-list'*) ;; *) echo "parent is not my check command, leaving $p alone"; continue;; esac
  kill $p; sleep 2; kill -0 $p 2>/dev/null && { echo "still there, SIGKILL"; kill -9 $p; sleep 1; }
  kill -0 $p 2>/dev/null && echo "lvs $p STILL RUNNING" || echo "lvs $p gone"
done
sleep 3
echo "== processes of my check command still present:"; ps -eo pid=,etimes=,args= | grep -F 'out=$(qvm-ls --raw-list' | grep -v grep | cut -c1-110
echo "== any lvs left:"; ps -eo pid=,etimes=,args= | awk '$3=="lvs"' | cut -c1-100
echo "== other lane's processes (untouched):"; ps -eo pid=,etimes=,args= | grep -E "[l]vm lvrename|[r]pm -Uvh|REBASE-1006/[r]un.sh" | cut -c1-120
