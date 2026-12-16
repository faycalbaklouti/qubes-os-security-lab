#!/usr/bin/env bash
# Builds the #19 proof folder for tree 3c528710 in proof19/ (README.md is written separately): this tree's five arm logs,
# its build logs, the scripts that ran, with the host name, boot IDs and lab paths scrubbed. Then reports what is left.
set -euo pipefail
L=/srv/lanes/RESUBMIT-V3-core-agent-windows
P=$L/proof19
rm -rf "$P/runs" "$P/build" "$P/scripts"
mkdir -p "$P/runs" "$P/build" "$P/scripts"
scp -q 'perf3bm:/root/e2e/RV3W/runs/*.log' "$P/runs/"
cp "$L/build19/run-build.log" "$P/build/run-build.log"
scp -q aws:/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-agent-windows/build19/run-build3.log "$P/build/run-build3.log"
cp "$L/build19/out/wu11-Release.log" "$L/build19/out/agent-main-Release.log" "$P/build/"
for f in agent-pr19c-Release.log agent-pr19c-Debug.log; do cp "$L/build19/out3/x/$f" "$P/build/$f"; done
for f in arms.sh rv3-scenario.ps1 rv3-ident-cases.ps1 rv3-ident.cs rv3-connect.ps1 rv3-setup.ps1 rv3-swap.ps1 rv3-boot.ps1 \
         gui-check.sh wrun.sh wpush.sh push-variant.sh table.py; do
    cp "$L/e2e19/$f" "$P/scripts/$f"
done
cp "$L/build19/run-build.sh" "$L/build19/run-build3.sh" "$L/build19/rv3-build.ps1" "$P/scripts/"
find "$P/runs" "$P/build" "$P/scripts" -type f | while read -r f; do
    sed -i -E 's# ?dom0 boot_id=[0-9a-f-]+##g; s#boot_id=[0-9a-f-]+##g; s#\$\(cat /proc/sys/kernel/random/boot_id\)##g; s#perf[0-9]bm#dom0#g; s#/root/e2e/RV3W#/root/e2e/test#g; s#/srv/qubes-lab/runs/completion-20261212/[A-Za-z0-9_-]+#/srv/test#g; s#RESUBMIT-[A-Za-z0-9-]+#test#g' "$f"
done
echo "left: $(grep -r -c -E 'boot_id=[0-9a-f]|perf[0-9]bm|RESUBMIT|ip-172|/srv/qubes-lab|aws[0-9]?\b' "$P/runs" "$P/build" "$P/scripts" | awk -F: '{s+=$2} END {print s+0}')"
find "$P" -type f | sort | sed "s#$P/##"
