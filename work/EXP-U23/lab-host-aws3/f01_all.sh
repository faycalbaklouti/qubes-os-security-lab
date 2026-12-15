#!/bin/bash
# EXP-U23 finding 01: all arms in order (stock, regression on stock, fix, regression with fix, normal restore,
# fix reverted). Run as root in the lab u23 dom0, in the background; each phase logs to f01/<phase>-<label>.log.
cd /root/completion-20261212/EXP-U23 || exit 1
S=./paranoid_e2e.sh
$S desktop
$S setup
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
