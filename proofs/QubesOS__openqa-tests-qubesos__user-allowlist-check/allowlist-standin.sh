#!/bin/sh
# Stand-in for the "Am I affected?" check of the advisory: a transient systemd unit that
# loads an environment file the way api/gitlab-api.service does (EnvironmentFile=-...),
# and the command from the advisory run against it. Not an openQA server.
set -u
U=allowlist-standin
F=/run/allowlist-standin.env

check() {
    tr '\0' '\n' < /proc/$(systemctl show -p MainPID --value "$U")/environ | grep '^USER_ALLOWLIST='
    echo "exit status of grep: $?"
}

start_unit() {
    systemctl stop "$U" 2>/dev/null
    systemctl reset-failed "$U" 2>/dev/null
    systemd-run --quiet --unit="$U" -p Type=exec -p EnvironmentFile=-"$F" /bin/sleep 300
}

echo "date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "boot_id: $(cat /proc/sys/kernel/random/boot_id)"
echo "systemd: $(systemctl --version | head -1)"
echo "unit under test: transient $U, /bin/sleep with EnvironmentFile=-$F"
echo

echo "=== case 1: two logins, no quotes"
printf 'USER_ALLOWLIST=login-one login-two\n' > "$F"
start_unit
check

echo "=== case 2: empty value"
printf 'USER_ALLOWLIST=\n' > "$F"
start_unit
check

echo "=== case 3: commented-out line"
printf '#USER_ALLOWLIST=login-one\n' > "$F"
start_unit
check

echo "=== case 4: no environment file"
rm -f "$F"
start_unit
check

echo "=== case 5: file changed, service not restarted"
printf 'USER_ALLOWLIST=login-one\n' > "$F"
check

echo "=== case 6: after the restart"
start_unit
check

echo "=== case 7: service stopped"
systemctl stop "$U"
systemctl reset-failed "$U" 2>/dev/null
echo "MainPID of the stopped unit: $(systemctl show -p MainPID --value "$U")"
check

echo "=== cleanup"
rm -f "$F"
systemctl is-active "$U"
