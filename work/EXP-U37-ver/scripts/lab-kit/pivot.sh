#!/bin/sh
# Run as the unprivileged user in a qube that is not part of SecureDrop Workstation.
arm=$1
me=$(qubesdb-read /name)
echo "caller=$me arm=$arm"
printf 'U37V-DIRECT-%s from %s\n' "$arm" "$me" | timeout 300 qrexec-client-vm sd-log securedrop.Log
echo "direct_sd_log_rc=$?"
timeout 1200 qrexec-client-vm @dispvm qubes.VMShell <<EOF
echo "pivot_host=\$(qubesdb-read /name) uid=\$(id -u)"
echo "pivot_vm_config_SD_MIME_HANDLING=\$(qubesdb-read /vm-config/SD_MIME_HANDLING 2>/dev/null || echo none)"
printf 'U37V-PIVOT-%s via %s\n' "$arm" "\$(qubesdb-read /name)" | timeout 300 qrexec-client-vm sd-log securedrop.Log
echo "pivot_sd_log_rc=\$?"
EOF
echo "pivot_rc=$?"
