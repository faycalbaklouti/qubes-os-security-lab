#!/bin/bash
# wprep.sh <v> <planted: vbox|cmd|both|none>: put the installer in Downloads, plus planted VBoxManage.exe and/or cmd.exe
# next to it (stand-ins for files that landed in Downloads), open Downloads in Explorer
V=$1; P=$2; W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e; cd $W
bash wq.sh 'del /q C:\Users\user\Downloads\* 2>NUL & del /q C:\Users\Public\l7b-planted-ran.txt 2>NUL'
bash wq.sh "copy /y C:\\l7b\\WhonixInstaller-$V.exe C:\\Users\\user\\Downloads\\ >NUL"
case $P in vbox|both) bash wq.sh 'copy /y C:\l7b\VBoxManage-planted.exe C:\Users\user\Downloads\VBoxManage.exe >NUL';; esac
case $P in cmd|both) bash wq.sh 'copy /y C:\l7b\VBoxManage-planted.exe C:\Users\user\Downloads\cmd.exe >NUL';; esac
bash wq.sh 'dir C:\Users\user\Downloads'
export QMP_EVENTLOG=$W/shots/events-$V-$P.jsonl
Q="python3 -W ignore qmp.py vm/qmp.sock"
bash wq.sh "schtasks /create /f /tn rv3open /sc once /st 23:59 /it /ru user /tr \"explorer.exe /select,C:\Users\user\Downloads\WhonixInstaller-$V.exe\"" 
bash wq.sh "schtasks /run /tn rv3open"
sleep 25
bash wq.sh "schtasks /delete /f /tn rv3open"
$Q shot shots/$V-$P-explorer.png
