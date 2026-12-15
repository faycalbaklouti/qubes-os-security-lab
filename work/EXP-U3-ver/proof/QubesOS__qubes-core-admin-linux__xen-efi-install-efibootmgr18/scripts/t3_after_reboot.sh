#!/bin/bash
. /root/t/t_common.sh
NEW=$(cat /root/t/NEWKVER)
hdr "PHASE 3: after reboot, which dom0 kernel did xen.efi start?"
efi_lines
echo "uname -r: $(uname -r)  expected: $NEW"
xl info 2>/dev/null | grep -E 'xen_version|xen_commandline' || grep -o 'Xen version [^ ]*' /sys/hypervisor/compilation/compile_date 2>/dev/null; echo "xen $(cat /sys/hypervisor/version/major).$(cat /sys/hypervisor/version/minor)$(cat /sys/hypervisor/version/extra)"
journalctl -k -b | grep -m3 -E 'Linux version|Xen version|Command line'
