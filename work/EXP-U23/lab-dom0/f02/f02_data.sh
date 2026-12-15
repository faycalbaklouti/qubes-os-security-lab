#!/bin/bash
# EXP-U23 finding 02 evidence (existing issue QubesOS/qubes-issues#11371): with the stale guivm-sys-gui tag, can sys-gui
# ('ro' formula policy) copy the private data of a disposable of an out-of-scope dvm template into its own qube?
set -u
D=/root/completion-20261212/EXP-U23
F=$D/f02
exec > >(tee -a $F/data-path-stock.log) 2>&1
echo "=== f02 data path start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
SEC=$(cat $D/secret.txt)
echo "before: e2e-u23-in1 has the marker? $(qvm-start --skip-if-running e2e-u23-in1 >/dev/null; qvm-run -p e2e-u23-in1 'cat /home/user/u23-dvm-secret 2>&1' </dev/null)"
qvm-shutdown --wait e2e-u23-in1
echo "--- from inside sys-gui: start the disposable, take a clone token for its private volume, clone it into e2e-u23-in1"
qvm-run -p sys-gui 'qrexec-client-vm e2e-u23-ndisp admin.vm.Start </dev/null | od -An -c | head -1
T=$(qrexec-client-vm e2e-u23-ndisp admin.vm.volume.CloneFrom+private </dev/null | tail -c +3)
echo "CloneFrom token length: ${#T}"
printf %s "$T" | qrexec-client-vm e2e-u23-in1 admin.vm.volume.CloneTo+private | od -An -c | head -1' </dev/null
qvm-ls --raw-data -O NAME,STATE e2e-u23-ndisp e2e-u23-in1
echo "--- after: what e2e-u23-in1 (sys-gui's own qube) now holds"
qvm-start e2e-u23-in1
qvm-run -p e2e-u23-in1 'cat /home/user/u23-dvm-secret 2>&1' </dev/null
if qvm-run -p e2e-u23-in1 'cat /home/user/u23-dvm-secret' </dev/null 2>/dev/null | grep -q "DVMSECRET$SEC"; then
  echo "RESULT: sys-gui copied the private data of the dom0-assigned disposable template into its own qube"
else
  echo "RESULT: no data copied"
fi
qvm-shutdown --wait e2e-u23-in1; qvm-kill e2e-u23-ndisp 2>/dev/null; true
echo "=== f02 data path end $(date -u +%FT%TZ)"
