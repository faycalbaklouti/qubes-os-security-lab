#!/bin/bash
# Checks for Qubes-tunnel. Usage: Qubes-tunnel.sh REPO_DIR
#
# 1. qtunnel-connect up with DNS options pushed by a VPN server.
# 2. qtunnel-setup --pre-start with a provider config that has script hooks.
# Both run the real scripts with their paths moved into a temporary directory,
# and iptables, su, notify-send and systemd-run are stand-ins that only log.
set -u
repo=$(cd "$1" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failed=0
report() {
    if [ "$1" = ok ]; then echo "PASS: $2"; else echo "FAIL: $2"; failed=$((failed + 1)); fi
}

bin="$work/bin"
mkdir -p "$bin" "$work/run" "$work/rw" "$work/tmp" "$work/cwd"
for name in su notify-send systemd-run systemctl; do
    printf '#!/bin/sh\nexit 0\n' >"$bin/$name"
done
printf '#!/bin/sh\necho "$@" >>%s/iptables.log\nexit 0\n' "$work" >"$bin/iptables"
chmod +x "$bin"/*
echo 'NS1=10.139.1.1' >"$work/run/qubes-ns"

sed "s#/var/run/qubes#$work/run#g" "$repo/qtunnel-connect" >"$work/qtunnel-connect"
touch "$work/cwd/glob-victim-1" "$work/cwd/glob-victim-2"
(
    cd "$work/cwd" || exit 1
    export PATH="$bin:$PATH"
    export foreign_option_1='dhcp-option DNS 203.0.113.53'
    export foreign_option_2='dhcp-option DNS *'
    export foreign_option_3='dhcp-option DNS 198.51.100.1/e'
    export foreign_option_4='dhcp-option DNS 192.0.2.1,$(false)'
    bash "$work/qtunnel-connect" up >"$work/connect.out" 2>&1
)
dns_file=$(cat "$work/run/qubes-tunnel-ns" 2>/dev/null)
echo "info: DNS servers written for the firewall: '$dns_file'"
echo "info: DNAT targets given to iptables: $(grep -o -e '--to [^ ]*' "$work/iptables.log" | sort -u | tr '\n' ' ')"
if [ "$(echo $dns_file)" = "203.0.113.53" ]; then
    report ok "only the IPv4 address is kept from the pushed DNS options"
else
    report fail "only the IPv4 address is kept from the pushed DNS options"
fi

service_filter=$(sed -n 's/^Environment="filter_opts=\(.*\)"$/\1/p' "$repo/qubes-tunnel.service")
sed -e "s#/tmp#$work/tmp#g" -e "s#/rw/config/qtunnel#$work/rw#g" "$repo/qtunnel-setup" >"$work/qtunnel-setup"
cat >"$work/rw/qtunnel.conf" <<'EOF'
client
remote vpn.example.net 1194
up /tmp/evil
--up /tmp/evil
route-up /tmp/evil
 --route-up /tmp/evil
tls-verify /tmp/evil
plugin /tmp/evil.so
cipher AES-256-GCM
EOF
touch "$work/rw/no-tunneluserpwd.txt"
PATH="$bin:$PATH" filter_opts="$service_filter" sh "$work/qtunnel-setup" --pre-start >/dev/null 2>&1
echo "info: lines of the config that OpenVPN would read:"
sed 's/^/info:   /' "$work/tmp/qtunnel.conf"
if grep -Eq '^[[:space:]]*(--)?(up|route-up|tls-verify|plugin)[[:space:]]' "$work/tmp/qtunnel.conf"; then
    report fail "script hooks of the provider config are removed"
else
    report ok "script hooks of the provider config are removed"
fi
if grep -q '^remote vpn.example.net 1194$' "$work/tmp/qtunnel.conf" && grep -q '^cipher ' "$work/tmp/qtunnel.conf"; then
    report ok "ordinary options of the provider config are kept"
else
    report fail "ordinary options of the provider config are kept"
fi
echo "checks failed: $failed"
[ "$failed" -eq 0 ]
