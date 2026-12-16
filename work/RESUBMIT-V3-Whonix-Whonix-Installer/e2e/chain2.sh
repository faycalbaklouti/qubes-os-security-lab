#!/bin/bash
# chain2.sh: after chain.sh, run this branch with the Hyper-V disable option (no stand-ins)
cd /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e
until grep -q CHAIN_DONE logs/chain.out; do sleep 30; done
bash wrun-hv.sh pr5 none; echo "pr5-hyperv exit $?"
bash wq.sh "type C:\\Users\\user\\AppData\\Local\\WhonixInstaller-pr5\\DisableHyperV.bat" > logs/pr5-hyperv-bat.txt 2>&1
echo CHAIN2_DONE
