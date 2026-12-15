#!/bin/sh
# Runs in dom0, detached: the regression cases on stock main and on the current commit a4ebd2ca (reproduces the round-2 points before any code change)
cd /root/completion-20261212/RESUBMIT-CODE-builderv2 || exit 1
sh arms.sh regress stock > run-regress-stock.log 2>&1; echo "REGRESS_STOCK_DONE=$?"
sh arms.sh regress fixed > run-regress-a4ebd2ca.log 2>&1; echo "REGRESS_A4EBD2CA_DONE=$?"
echo ALL_REGRESS_R2_DONE
