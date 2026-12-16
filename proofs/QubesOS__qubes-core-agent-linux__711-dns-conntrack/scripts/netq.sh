#!/bin/bash
S=/usr/lib/qubes/qubes-setup-dnat-to-ns
resolved() { systemctl -q is-active systemd-resolved; }
cmd=$1
shift
case $cmd in
versions)
    . /etc/os-release
    echo "$PRETTY_NAME; kernel $(uname -r); SELinux $(getenforce 2>/dev/null || echo 'not present')"
    if [ -e /etc/debian_version ]; then dpkg-query -W -f='${Package} ${Version}\n' qubes-core-agent-networking nftables conntrack network-manager
    else rpm -q qubes-core-agent-networking nftables conntrack-tools NetworkManager; fi
    echo "systemd-resolved: $(systemctl is-active systemd-resolved)"
    sha256sum $S
    echo "[the script's runs while the qube started: journal of qubes-network-uplink@eth0.service and qubes-network.service]"
    journalctl -b -u 'qubes-network-uplink@eth0.service' -u qubes-network.service --no-pager -o cat | tail -9
    ;;
show)
    echo "--- net qube: $1"
    if resolved; then resolvectl dns 2>/dev/null | sed -n '1,2p'; else echo "resolv.conf: $(grep -v '^#' /etc/resolv.conf | tr '\n' ' ')"; fi
    nft list chain ip qubes dnat-dns | grep -E 'dnat|drop'
    echo "[conntrack entries of the client's sockets]"
    conntrack -L 2>/dev/null | sed -E 's/ (packets|bytes)=[0-9]+//g; s/ secctx=[^ ]+//; s/ use=[0-9]+//; s/ mark=0//' \
        | grep -E 'sport=40[0-9][0-9][0-9] ' | sort -t= -k4 || echo '(none)'
    ;;
setdns)
    if resolved; then resolvectl dns eth0 "$@"; else : > /etc/resolv.conf; for a in "$@"; do [ -n "$a" ] && echo "nameserver $a" >> /etc/resolv.conf; done; fi
    sleep 1
    $S; echo "qubes-setup-dnat-to-ns exit status: $?"
    ;;
rerun)
    $S; echo "qubes-setup-dnat-to-ns exit status of a run that changes nothing: $?"
    ;;
init)
    conntrack -F 2>/dev/null
    if resolved; then printf '# global DNS empty; the link DNS of eth0 is used\n' > /etc/resolv.conf; else echo "systemd-resolved is not running here: the script reads /etc/resolv.conf"; fi
    ;;
fakenft)
    mkdir -p /tmp/fake
    printf '#!/bin/sh\n[ "$1" = list ] && exec /usr/sbin/nft "$@"\necho "fake nft: load refused" >&2\nexit 1\n' > /tmp/fake/nft
    chmod +x /tmp/fake/nft
    if resolved; then resolvectl dns eth0 "$1"; else echo "nameserver $1" > /etc/resolv.conf; fi
    sleep 1
    PATH=/tmp/fake:$PATH $S 2>&1 | tail -3; echo "qubes-setup-dnat-to-ns exit status with a failing nft: ${PIPESTATUS[0]}"
    rm -f /tmp/fake/nft
    ;;
fakeconntrack)
    mkdir -p /tmp/fake
    printf '#!/bin/sh\necho "fake conntrack: Operation failed" >&2\nexit 1\n' > /tmp/fake/conntrack
    chmod +x /tmp/fake/conntrack
    if resolved; then resolvectl dns eth0 "$1"; else echo "nameserver $1" > /etc/resolv.conf; fi
    sleep 1
    PATH=/tmp/fake:$PATH $S 2>&1 | tail -3; echo "qubes-setup-dnat-to-ns exit status with a failing conntrack: ${PIPESTATUS[0]}"
    nft list chain ip qubes dnat-dns | grep -E 'dnat to|drop$'
    rm -f /tmp/fake/conntrack
    ;;
journal)
    echo "[lines from conntrack in this qube's journal since it started: $(journalctl -b --no-pager -o cat | grep -c 'flow entries have been deleted')]"
    ;;
esac
