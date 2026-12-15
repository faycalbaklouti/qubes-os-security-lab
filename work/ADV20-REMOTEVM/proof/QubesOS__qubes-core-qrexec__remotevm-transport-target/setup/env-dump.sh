#!/bin/bash
# Versions and identity of one test system (run in dom0).
mkdir -p /root/adv20/logs/environment
{
    echo "boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
    cat /etc/qubes-release
    uname -r
    xl info | grep -E 'xen_version|xen_extra'
    rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 qubes-core-dom0 \
        qubes-core-dom0-linux qubes-core-admin-client qubes-desktop-linux-manager qubes-gui-daemon xen-hypervisor
    echo "installed parser.py: $(sha256sum /usr/lib/python3*/site-packages/qrexec/policy/parser.py)"
    echo "template: $(qubes-prefs default_template)"
    for q in a20-relay air-relay; do
        qvm-check -q --running "$q" 2> /dev/null && qvm-run -q -p --no-gui "$q" 'rpm -q qubes-core-qrexec qubes-core-agent openssh-clients socat | sed "s/^/  in a template-based qube: /"' < /dev/null
    done
    echo "pending dom0 updates (current + security-testing), from qubes-dom0-update --check-only:"
    sed -n '/Available updates/,$p' /root/adv20/update-check2.log | sed 's/^/  /'
    echo "RemoteVMs:"
    for r in $(qvm-ls --raw-data --fields NAME,CLASS | awk -F'|' '$2 == "RemoteVM" {print $1}'); do
        echo "  $r: relayvm=$(qvm-prefs "$r" relayvm) transport_rpc=$(qvm-prefs "$r" transport_rpc) tags=$(qvm-tags "$r" list | tr '\n' ' ')"
    done
} > /root/adv20/logs/environment/versions.txt 2>&1
cat /root/adv20/logs/environment/versions.txt
