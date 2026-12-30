#!/bin/bash
## Runs replace-ips and the qubes.SetDateTime service of Whonix/qubes-whonix
## with a stand-in for qubesdb-read, and reads the lists of the package.
##
## Usage: qubes_whonix_harness.sh TREE
## TREE is a checkout of Whonix/qubes-whonix. Needs root and python3.

set -o nounset
HARNESS_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=lib.sh
source "${HARNESS_DIR}/lib.sh"
TREE="$(cd "$1" && pwd)"
enter_namespace "$@"

overlay /etc /usr/share /usr/libexec /home /var/cache /run

stub qubesdb-read 'case "$1" in
   /qubes-ip) printf "%s\n" "10.137.0.10" ;;
   /qubes-gateway) printf "%s\n" "10.137.0.30" ;;
   /qubes-netvm-gateway) printf "%s\n" "10.137.0.50" ;;
   *) exit 1 ;;
esac'
stub systemctl 'exit 0'

reset_saved_addresses() {
   rm -rf /var/cache/qubes-whonix
   mkdir -p /var/cache/qubes-whonix
   printf '%s' "$1" > /var/cache/qubes-whonix/whonix-ip-gateway
   printf '%s' "$2" > /var/cache/qubes-whonix/whonix-ip-local
}

echo "# replace-ips on a Workstation whose new address is the old address of its Gateway"
mkdir -p /usr/share/anon-ws-base-files /usr/libexec/helper-scripts/leak-tests /usr/share/anon-apps-config /home/user/.xchat2 /home/user/.config/hexchat
: > /usr/share/anon-ws-base-files/workstation
reset_saved_addresses 10.137.0.10 10.137.0.20
printf '%s\n' 'nameserver 10.137.0.10' > /etc/resolv.conf
printf '%s\n' 'workstation = "10.137.0.20"' > /usr/libexec/helper-scripts/leak-tests/simple_ping.py
python3 -B "${TREE}/usr/lib/qubes-whonix/replace-ips" > "${WORK}/replace.out" 2>&1
check "replace-ips succeeds" test $? -eq 0
check "the Gateway address in resolv.conf is the new one" \
   grep -qx 'nameserver 10.137.0.30' /etc/resolv.conf
check "the Workstation address in simple_ping.py is the new one, not the Gateway address" \
   grep -qx 'workstation = "10.137.0.10"' /usr/libexec/helper-scripts/leak-tests/simple_ping.py
check "both saved addresses are the new ones" \
   bash -c '[ "$(cat /var/cache/qubes-whonix/whonix-ip-gateway)" = 10.137.0.30 ] && [ "$(cat /var/cache/qubes-whonix/whonix-ip-local)" = 10.137.0.10 ]'

echo "# replace-ips on a Gateway"
rm /usr/share/anon-ws-base-files/workstation
mkdir -p /usr/share/anon-gw-base-files /usr/share/tor
: > /usr/share/anon-gw-base-files/gateway
reset_saved_addresses 10.152.152.10 10.152.152.11
printf '%s\n' 'ControlPort 10.152.152.10:9051' > /usr/share/tor/tor-service-defaults-torrc.anondist
printf '%s\n' 'ControlPort 10.152.152.10:9051' > /usr/share/tor/tor-service-defaults-torrc.anondist.base
python3 -B "${TREE}/usr/lib/qubes-whonix/replace-ips" > "${WORK}/replace.out" 2>&1
check "the generated torrc gets the address of the Qubes netvm gateway" \
   grep -qx 'ControlPort 10.137.0.50:9051' /usr/share/tor/tor-service-defaults-torrc.anondist
check "the .base file of the package is not changed" \
   grep -qx 'ControlPort 10.152.152.10:9051' /usr/share/tor/tor-service-defaults-torrc.anondist.base

echo "# package lists"
check "qvm-sync-clock.anondist is installed and displaced" \
   bash -c '[ -f "$1/usr/bin/qvm-sync-clock.anondist" ] && grep -qx "/usr/bin/qvm-sync-clock.anondist" "$1/debian/qubes-whonix.displace"' _ "${TREE}"
check "the trigger watches the simple_ping.py that replace-ips edits" \
   bash -c 'grep -q "\"/usr/libexec/helper-scripts/leak-tests/simple_ping.py\"" "$1/usr/lib/qubes-whonix/replace-ips" && grep -qx "interest-noawait /usr/libexec/helper-scripts/leak-tests/simple_ping.py" "$1/debian/qubes-whonix.triggers"' _ "${TREE}"

echo "# qubes.SetDateTime.anondist"
service="${TREE}/etc/qubes-rpc/qubes.SetDateTime.anondist"
rm -rf /run/qubes-whonix
head -c 1000 /dev/zero | tr '\0' 'A' | "${service}" > /dev/null 2>&1
check "a long line without a newline still leaves the file, cut to 64 characters" \
   bash -c '[ -f /run/qubes-whonix/qubes.SetDateTime ] && [ "$(wc -c < /run/qubes-whonix/qubes.SetDateTime)" -le 65 ]'
rm -rf /run/qubes-whonix
printf '2026-12-30T12:00:00\033[31m\n' | "${service}" > /dev/null 2>&1
check "a control character is removed from the timestamp" \
   bash -c '[ -f /run/qubes-whonix/qubes.SetDateTime ] && ! grep -q "$(printf "\033")" /run/qubes-whonix/qubes.SetDateTime && grep -q "^2026-12-30T12:00:00" /run/qubes-whonix/qubes.SetDateTime'

finish
