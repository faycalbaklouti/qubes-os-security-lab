#!/bin/bash
K=/root/completion-20261212/EXP-U37-ver
P=$K/logs/ALL.progress
while ! grep -q ALL_DONE "$P"; do sleep 10; done
echo "START collect $(date -u +%FT%TZ)" >> "$P"
bash "$K/run.sh" collect
echo "COLLECT_DONE $(date -u +%FT%TZ)" >> "$P"
bash "$K/f04.sh"
echo "F04_DONE $(date -u +%FT%TZ)" >> "$P"
