#!/bin/bash
# wrun.sh <v> <planted> [row]: reset to the clean snapshot, plant, start the installer from Downloads (select + Enter in
# Explorer, so its working directory is Downloads), click through the wizard, record the result
V=$1; P=$2; ROW=${3:-333}; W=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e; cd $W
bash wsnap.sh load clean > /dev/null; sleep 15
bash wkill.sh > /dev/null 2>&1
bash wprep.sh $V $P > logs/prep-$V-$P.txt 2>&1
started=0
sleep 5
WAIT=2 bash wdo.sh $V-$P 01 click 860 277 > /dev/null
WAIT=5 bash wdo.sh $V-$P 02 keys ret > /dev/null
for try in 1; do
  for i in $(seq 120); do
    bash wq.sh "tasklist /fi \"imagename eq WhonixInstaller-$V.exe\"" | grep -q WhonixInstaller && { started=1; break; }
    sleep 5
  done
  [ $started = 1 ] && break
done
echo "installer started=$started after try $try" | tee -a logs/prep-$V-$P.txt
[ $started = 1 ] || exit 3
sleep 30
bash wizard-hv.sh $V-$P > /dev/null
sleep 150
WAIT=1 bash wdo.sh $V-$P w09 move 600 650 > /dev/null
bash wres.sh $V-$P
