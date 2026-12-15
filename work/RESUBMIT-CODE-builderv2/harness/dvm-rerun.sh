#!/bin/sh
# Runs in dom0: second try of the disposable template's setup. Its first boot
# resizes the root filesystem, which took longer than the default 120 s qrexec timeout.
set -e
L=/root/completion-20261212/RESUBMIT-CODE-builderv2
cd "$L"
D=qubes-builder-dvm
qvm-prefs "$D" qrexec_timeout 900
qvm-shutdown --wait --timeout 120 "$D" 2>/dev/null || true
echo "start $(date -u +%FT%TZ)"
qvm-run -q -p -u root "$D" 'sh -s' < dvm-setup.sh
qvm-shutdown --wait --timeout 300 "$D"
echo "end $(date -u +%FT%TZ)"
echo DVM-SETUP-OK
