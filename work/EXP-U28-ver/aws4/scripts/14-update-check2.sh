#!/bin/bash
echo "== dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "== qubes-dom0-update --enablerepo=qubes-dom0-security-testing --check-only"
timeout 1500 qubes-dom0-update --enablerepo=qubes-dom0-security-testing --check-only < /dev/null > /root/u28v/out/check-only.txt 2>&1; rc=$?
grep -v -E "Curl error|^$" /root/u28v/out/check-only.txt | tail -70
echo "[check-only rc=$rc $(date -u +%T)]   (0 = no updates, 100 = updates available)"
