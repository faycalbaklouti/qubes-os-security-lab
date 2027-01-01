#!/bin/bash
## Runs network-proxy-setup from TREE on a copy with stand-ins for qubesdb-read,
## ip, ifconfig and ethtool, so no interface is touched.
## usage: test_network_proxy_setup.sh TREE ARM
## ARM is one of: no-gateway-key, empty-gateway6, both-addresses
set -o nounset
tree=$1
arm=$2
scr=$(mktemp -d) || exit 2
trap 'rm -rf -- "$scr"' EXIT
mkdir -p "$scr/usr/share/anon-gw-base-files" "$scr/bin" "$scr/lib"
touch "$scr/usr/share/anon-gw-base-files/gateway"
: > "$scr/calls"
cp "$tree/usr/lib/qubes-whonix/utility_functions.sh" "$scr/lib/" || exit 2
sed -e "s#/usr/lib/qubes-whonix/utility_functions.sh#$scr/lib/utility_functions.sh#" \
    -e "s#/run/qubes/this-is-templatevm#$scr/no-template#" \
    -e "s#/usr/share/anon-gw-base-files/gateway#$scr/usr/share/anon-gw-base-files/gateway#" \
    -e "s#/sbin/ifconfig#$scr/bin/ifconfig#g" \
    -e "s#/sbin/ethtool#$scr/bin/ethtool#g" \
    "$tree/usr/lib/qubes-whonix/init/network-proxy-setup" > "$scr/network-proxy-setup" || exit 2
cat > "$scr/bin/qubesdb-read" <<EOF
#!/bin/bash
case "\$1" in
/qubes-netvm-gateway) [ "$arm" = no-gateway-key ] && exit 1; echo 10.137.0.5 ;;
/qubes-netvm-netmask) echo 255.255.255.255 ;;
/qubes-netvm-gateway6) case "$arm" in empty-gateway6) echo ;; both-addresses) echo fd09::5 ;; *) exit 1 ;; esac ;;
*) exit 1 ;;
esac
EOF
cat > "$scr/bin/ifconfig" <<EOF
#!/bin/bash
echo "ifconfig \$*" >> "$scr/calls"
case "\$*" in *" /128"*) exit 1 ;; esac
EOF
cat > "$scr/bin/ethtool" <<EOF
#!/bin/bash
exit 0
EOF
cat > "$scr/bin/ip" <<EOF
#!/bin/bash
[ "\$1 \$2" = "link show" ] && exit 1
exit 0
EOF
chmod +x "$scr"/bin/*
PATH="$scr/bin:$PATH" bash "$scr/network-proxy-setup" > "$scr/out" 2>&1
rc=$?
case $arm in
no-gateway-key)
    [ "$rc" = 0 ] && ! grep -q . "$scr/calls" ;;
empty-gateway6)
    [ "$rc" = 0 ] && grep -q 'ifconfig eth1 up' "$scr/calls" && ! grep -q 'inet6' "$scr/calls" ;;
both-addresses)
    [ "$rc" = 0 ] && grep -q 'ifconfig eth1 inet6 add fd09::5/128' "$scr/calls" && grep -q 'ifconfig eth1 up' "$scr/calls" ;;
*) exit 2 ;;
esac
