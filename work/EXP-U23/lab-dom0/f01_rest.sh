#!/bin/bash
# EXP-U23 finding 01, remaining arms (backup already in e2e-u23-store).
cd /root/completion-20261212/EXP-U23 || exit 1
S=./paranoid_e2e.sh
mv -f f01/restore-stock.log f01/restore-stock-waitforsession-failed.log 2>/dev/null
$S restore stock
$S setup-reg
$S restore-reg stock
$S swap-patched
$S restore patched
$S restore-reg patched
$S normal-restore patched
$S swap-stock
$S restore stock-reverted
date -u > f01/DONE
