#!/bin/bash
P=/srv/qubes-lab/runs/completion-20261212/L7b/proof/Whonix__Whonix-Installer__5; cd $P
python3 ../../mktraces.py traces.md "master, VBoxManage.exe and cmd.exe next to the installer=logs/result-base-both.txt" "master, only cmd.exe next to the installer=logs/result-base-cmd.txt" "This PR, both files next to the installer=logs/result-pr5-both.txt" "Regression: start Whonix-Gateway after the PR install=logs/pr5-gateway-start.txt" "master, no files next to the installer, C:\Tools\VBoxManage.exe planted by a standard user=logs/result-base-fresh.txt" "Planting C:\Tools\VBoxManage.exe as the standard user e2eu=logs/plant-e2eu.txt"
grep -rIl "54\.145\|44\.255\|aws4\|perf2bm" . || echo clean
