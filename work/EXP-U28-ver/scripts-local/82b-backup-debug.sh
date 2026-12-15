#!/bin/bash
D=/root/e2e/u28v; B=$D/bk; mkdir -p $B/dbg
Q=e2e-u28v-bk
qvm-check -q $Q 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label gray --prop netvm= --prop memory=800 --prop maxmem=0 $Q
echo "--- usage:"; qvm-backup --help | sed -n 1,12p
echo "--- run:"; timeout 300 qvm-backup --yes --passphrase-file $B/pass $B/dbg/ $Q </dev/null > $B/dbg.out 2>&1; echo "[rc=$?]"
cut -c1-200 $B/dbg.out | tail -40
ls -la $B/dbg/; id
