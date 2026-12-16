#!/bin/sh
self=$(qubesdb-read /name)
target=${self#disp-mgmt-}
{
    echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) qubes.AnsibleVM ran from the private volume of $self"
    archive=$(ls -t /home/user/QubesIncoming/dom0/*.tar | head -n 1)
    echo "archive received from dom0: ${archive##*/}"
    tar -xOf "$archive" --wildcards "*host_vars/$target.yaml" | grep example_var
    echo "id -u in $target over qubes.VMRootShell: $(echo 'id -u' | qrexec-client-vm "$target" qubes.VMRootShell)"
} 2>&1 | tee -a /home/user/service-from-backup.log >&2
sync
exec /etc/qubes-rpc/qubes.AnsibleVM
