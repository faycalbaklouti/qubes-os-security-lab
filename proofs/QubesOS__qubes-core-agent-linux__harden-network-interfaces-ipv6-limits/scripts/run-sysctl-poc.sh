#!/bin/bash
# Runs inside a privileged Fedora 44 container (own network namespace).
# $1 = sysctl file, $2.. = extra systemd-sysctl args besides the stock vif-route-qubes prefixes
set -u
conf="$1"; shift
vif=vif9.0
ip link add "$vif" type dummy
show() {
  for k in net/ipv6/max_hbh_length net/ipv6/max_dst_opts_length net/ipv4/conf/$vif/send_redirects net/ipv6/conf/$vif/accept_ra; do
    printf "%-36s %s\n" "$k" "$(cat /proc/sys/$k)"
  done
}
echo "# systemd: $(rpm -q systemd)  kernel: $(uname -r)"
echo "# before"; show
echo "# exact command from network/vif-route-qubes (online, harden-network-interfaces enabled)"
/usr/lib/systemd/systemd-sysctl \
    "--prefix=/net/ipv4/conf/all" \
    "--prefix=/net/ipv4/neigh/all" \
    "--prefix=/net/ipv6/conf/all" \
    "--prefix=/net/ipv6/neigh/all" \
    "--prefix=/net/ipv4/conf/$vif" \
    "--prefix=/net/ipv4/neigh/$vif" \
    "--prefix=/net/ipv6/conf/$vif" \
    "--prefix=/net/ipv6/neigh/$vif" \
    "$@" \
    -- \
    "$conf"
echo "# systemd-sysctl exit status: $?"
echo "# after"; show
