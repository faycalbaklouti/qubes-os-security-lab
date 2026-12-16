#!/bin/bash
# wrun.sh <v> <planted>: reset to the clean snapshot, plant, start the installer from Downloads (select + Enter in
# Explorer, so its working directory is Downloads), click through the wizard, record the result
V=$1; P=$2; ROW=${3:-333}; W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e; cd $W
bash wsnap.sh load clean > /dev/null; sleep 10
bash wkill.sh > /dev/null
bash wprep.sh $V $P > logs/prep-$V-$P.txt 2>&1
sleep 8
WAIT=2 bash wdo.sh $V-$P 01 click 393 $ROW > /dev/null
WAIT=5 bash wdo.sh $V-$P 02 keys ret > /dev/null
for i in $(seq 40); do bash wq.sh "tasklist /fi \"imagename eq WhonixInstaller-$V.exe\"" | grep -q WhonixInstaller && break; sleep 5; done
sleep 30
bash wizard.sh $V-$P > /dev/null
sleep 150
WAIT=1 bash wdo.sh $V-$P w09 move 600 650 > /dev/null
bash wres.sh $V-$P
