#!/bin/bash
# chain3.sh: stock runs (both stand-ins, cmd.exe only), then this branch with the Hyper-V disable option
cd /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e
bash wrun.sh base both; echo "base-both exit $?"
bash wrun.sh base cmd; echo "base-cmd exit $?"
bash wrun-hv.sh pr5 none; echo "pr5-hyperv exit $?"
bash wq.sh "type C:\\Users\\user\\AppData\\Local\\WhonixInstaller-pr5\\DisableHyperV.bat" > logs/pr5-hyperv-bat.txt 2>&1
echo CHAIN3_DONE
