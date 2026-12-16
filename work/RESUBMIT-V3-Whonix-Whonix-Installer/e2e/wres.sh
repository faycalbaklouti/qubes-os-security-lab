#!/bin/bash
# wres.sh <tag>: record the installer's result in the Windows VM
W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e; cd $W; mkdir -p logs
{
echo "=== $1 $(date -u +%FT%TZ)"
bash wq.sh 'if exist C:\Users\Public\l7b-planted-ran.txt (echo PLANTED BINARY RAN: & type C:\Users\Public\l7b-planted-ran.txt) else (echo no stand-in ran: no C:\Users\Public\l7b-planted-ran.txt)'
bash wq.sh '"C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" --version & "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" list vms'
bash wq.sh 'dir /b "C:\Program Files\WhonixStarter" 2>NUL & dir /b C:\Tools'
} 2>&1 | tee logs/result-$1.txt
