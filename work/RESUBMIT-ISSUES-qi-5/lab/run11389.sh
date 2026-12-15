#!/bin/bash
mkdir -p /root/completion-20261212/qi5-11389
cd /root/completion-20261212/qi5-11389 || exit 1
run() { echo; echo "\$ $*"; eval "$@"; }
{
echo "== $(date -u +%FT%TZ) sys-gui-vnc pillar with a locked or empty password field (qubes-issues#11389)"
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "$(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info xen_version 2>/dev/null)"
rpm -q qubes-mgmt-salt-dom0-virtual-machines salt
echo "rpm -V qubes-mgmt-salt-dom0-virtual-machines: $(rpm -V qubes-mgmt-salt-dom0-virtual-machines; echo rc=$?)"
echo "pillar tops before: $(ls /srv/pillar/_tops/base/ | tr '\n' ' ')"
echo "Qubes OS runs here as a KVM guest (nested virtualization)."
echo
echo "######## steps as written in the issue"
run "qubesctl top.enable qvm.sys-gui-vnc pillar=true"
run "u=\$(getent group qubes | cut -d: -f4 | cut -d, -f1)"
run "printf 'root:*:20000:0:99999:7:::\n%s:!!:20000:0:99999:7:::\n' \"\$u\" > /run/shadow-test"
run "chmod 600 /run/shadow-test"
run "unshare -m bash -c 'mount --bind /run/shadow-test /etc/shadow && qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash'"
echo
echo "######## the same with an empty password field"
run "printf 'root:*:20000:0:99999:7:::\n%s::20000:0:99999:7:::\n' \"\$u\" > /run/shadow-test"
run "unshare -m bash -c 'mount --bind /run/shadow-test /etc/shadow && qubesctl --show-output pillar.get qvm:sys-gui-vnc-vm:password-hash'"
echo
echo "######## cleanup"
run "rm -f /run/shadow-test"
run "qubesctl top.disable qvm.sys-gui-vnc pillar=true"
echo
echo "pillar tops after: $(ls /srv/pillar/_tops/base/ | tr '\n' ' ')"
echo "rpm -V qubes-mgmt-salt-dom0-virtual-machines: $(rpm -V qubes-mgmt-salt-dom0-virtual-machines; echo rc=$?)"
echo "== $(date -u +%FT%TZ) DONE"
} 2>&1 | sed 's/\x1b\[[0-9;]*m//g' > run11389.log
