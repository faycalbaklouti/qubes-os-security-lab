#!/bin/bash
# chain.sh: the end-to-end runs for this tree, in order
cd /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e
bash wrun.sh pr5 both; echo "pr5-both exit $?"
bash wvm.sh; echo "gateway exit $?"
bash wrun.sh base both; echo "base-both exit $?"
bash wrun.sh base cmd; echo "base-cmd exit $?"
echo CHAIN_DONE
