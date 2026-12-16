#!/bin/bash
# Usage (inside privileged Fedora 44 container, own netns):
#   run-from-script.sh <path/to/vif-route-qubes> <path/to/81-qubes.conf.optional>
# Extracts the real "Harden against various attacks" block from vif-route-qubes
# and runs it for a dummy interface vif9.0 with harden-network-interfaces enabled.
set -u
script="$1"; conf="$2"
vif=vif9.0 command=online
ip link add "$vif" type dummy
qubesdb_read_bool () { return 0; }   # qvm-service <netvm> harden-network-interfaces on
block=$(awk "/^# Harden against various attacks/{p=1} p{print} p&&/^fi\$/{exit}" "$script")
block=${block//\/etc\/sysctl.d\/81-qubes.conf.optional/$conf}
show() {
  for k in net/ipv6/max_hbh_length net/ipv6/max_dst_opts_length net/ipv4/conf/$vif/send_redirects net/ipv6/conf/$vif/accept_ra net/ipv6/conf/$vif/autoconf; do
    printf "%-36s %s\n" "$k" "$(cat /proc/sys/$k)"
  done
}
echo "# systemd: $(rpm -q systemd)  kernel(container host): $(uname -r)"
echo "# block executed:"; printf "%s\n" "$block" | sed "s/^/    /"
echo "# before"; show
eval "$block"; echo "# block exit status: $?"
echo "# after"; show
