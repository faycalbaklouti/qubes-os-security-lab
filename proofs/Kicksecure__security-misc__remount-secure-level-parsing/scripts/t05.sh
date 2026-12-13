#!/bin/bash
# Finding 05: remount-secure option parsing on upstream master (54.3-1, developers repository; not in stable).
# Run as root inside a Whonix 18 qube. With remountsecure=N on the kernel command line it runs the tests of the
# service path, without it the command-line tests.
echo "vm=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
dpkg-query -W -f='${Package} ${Version} ${db:Status-Abbrev}\n' security-misc-shared
sha256sum /usr/bin/remount-secure
P=$(tr ' ' '\n' < /proc/cmdline | grep '^remountsecure' | paste -sd' ')
echo "kernel command line: ${P:-no remountsecure parameter}"
opts() { findmnt -no OPTIONS --target "$1" 2>/dev/null | tail -1 | tr ',' '\n' | grep -E '^(nosuid|nodev|noexec)$' | paste -sd,; }
state() { echo "    mount options now: /home [$(opts /home)]  /tmp [$(opts /tmp)]  /var/tmp [$(opts /var/tmp)]"; }
run() {
  local out rc
  out=$("$@" 2>&1); rc=$?
  echo "\$ $* -> exit $rc"
  printf '%s\n' "$out" | grep -E "INFO: level|INFO: --check|using noexec|unbound variable|ERROR|WARNING" | head -6 | sed 's/^/    /'
  local dev ok
  dev=$(printf '%s\n' "$out" | grep -c '^DEVIATION'); ok=$(printf '%s\n' "$out" | grep -c '^OK:')
  [ "$dev$ok" != "00" ] && echo "    audit lines: $ok OK, $dev DEVIATION; noexec expected on /home: $(printf '%s\n' "$out" | grep -E "/home'" | grep -c noexec)"
  return 0
}
state
if [ -n "$P" ]; then
  echo "--- what remount-secure.service runs: no arguments, level from the kernel command line"
  run remount-secure
  state
  systemctl reset-failed remount-secure.service 2>/dev/null
  systemctl start remount-secure.service; echo "\$ systemctl start remount-secure.service -> exit $?; state: $(systemctl is-active remount-secure.service)"
  journalctl -u remount-secure.service --no-pager -q -n 40 | grep -E "unbound variable|INFO: level|Failed|Finished" | tail -3 | sed -E 's/^[A-Za-z]+ +[0-9]+ [0-9:]+ [^ ]+ /    /' | cut -c1-170
  echo "--- a level on the command line should win over the kernel command line"
  run remount-secure 1 --force
else
  echo "--- level 1 on the command line"
  run remount-secure 1
  state
  echo "--- audit mode without a level (documented default: level 3)"
  run remount-secure --check
  echo "--- audit mode with level 1"
  run remount-secure --check 1
  echo "--- no arguments at all (must stay an error)"
  run remount-secure
  echo "--- levels 2 and 3 on the command line (worked before, must keep working)"
  run remount-secure 2 --force
  state
  run remount-secure 3 --force
  state
fi
