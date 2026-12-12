#!/bin/bash
# wplant4.sh: as above, with the planting commands in C:\l7b\plant.cmd and a longer wait for the runas password prompt
W=/srv/qubes-lab/runs/completion-20261212/L7b/whonix
cd $W; mkdir -p shots; export QMP_EVENTLOG=$W/shots/events-plant.jsonl
Q="python3 -W ignore qmp.py vm/qmp.sock"
P=$(cat vm/e2eu-pass.txt)
S="ssh -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i vm/win-build.key -p 22477 user@127.0.0.1"
printf '%s\r\n' '@echo off' '(whoami' 'whoami /groups | findstr /i "Mandatory"' 'mkdir C:\Tools' 'copy /y C:\l7b\VBoxManage-planted.exe C:\Tools\VBoxManage.exe' 'icacls C:\Tools' 'dir C:\Tools) > C:\Users\Public\l7b-plant.txt 2>&1' > /tmp/l7b-plant.cmd
scp -q -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -i vm/win-build.key -P 22477 /tmp/l7b-plant.cmd user@127.0.0.1:C:/l7b/plant.cmd; rm -f /tmp/l7b-plant.cmd
$Q keys alt+f4; sleep 2
$Q keys meta_l+r; sleep 2
$Q type 'runas /user:e2eu C:\l7b\plant.cmd'
$Q keys ret; sleep 6
$Q shot shots/plant-2-runas.png
QMP_EVENTLOG= $Q type "$P"; echo "{\"ev\": \"type\", \"text\": \"(password of e2eu)\", \"t\": \"$(date -u +%FT%T.%NZ)\"}" >> $QMP_EVENTLOG
$Q keys ret; sleep 10
$Q shot shots/plant-3-done.png
$S 'type C:\Users\Public\l7b-plant.txt'
