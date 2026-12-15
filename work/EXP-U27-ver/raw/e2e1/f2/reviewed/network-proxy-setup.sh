#!/usr/bin/sh

# Source Qubes library.
# shellcheck source=init/functions
. /usr/lib/qubes/init/functions

# Setup gateway for all the VMs this NetVM is servicing...
network=$(qubesdb-read /qubes-netvm-network 2>/dev/null)
if [ -n "${network}" ]; then

    # qubes-firewall is ordered before this service. If it is enabled but
    # did not start, forwarding would let connected qubes bypass their
    # firewall rules, so leave it off; the unit retries until it is up.
    if qsvc qubes-firewall && \
            ! systemctl -q is-active qubes-firewall.service; then
        echo "qubes-firewall is enabled but not running," \
            "not enabling IP forwarding" >&2
        exit 1
    fi

    if [ -e /proc/sys/kernel ] && ! [ -e /proc/sys/kernel/modules_disabled ]; then
        readonly modprobe_fail_cmd='true'
    else
        readonly modprobe_fail_cmd='false'
    fi

    modprobe netbk 2> /dev/null || modprobe xen-netback || "${modprobe_fail_cmd}"
    /usr/lib/qubes/qubes-setup-dnat-to-ns
    echo "1" > /proc/sys/net/ipv4/ip_forward
    # enable also IPv6 forwarding, if IPv6 is enabled
    gateway6=$(qubesdb-read /qubes-netvm-gateway6 ||:)
    if [ -n "$gateway6" ]; then
        echo 1 > /proc/sys/net/ipv6/conf/all/forwarding
    fi
fi
