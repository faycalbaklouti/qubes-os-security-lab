# Runs in the vault as root: the agent service and what it holds. Optional $1: first wait (at most 600 s) until the agent lists that many keys.
U=$(qubesdb-read /default-user 2>/dev/null || echo user)
if [ -n "${1:-}" ]; then
  i=0
  while [ $i -lt 600 ]; do
    n=$(runuser -u "$U" -- split-ssh list work 2>/dev/null | grep -c SHA256)
    [ "$n" -ge "$1" ] && break
    sleep 1; i=$((i + 1))
  done
fi
if command -v rpm >/dev/null && rpm -q qubes-split-ssh >/dev/null 2>&1; then pkg=$(rpm -q qubes-split-ssh); else pkg=$(dpkg-query -W -f '${Package} ${Version}' qubes-split-ssh); fi
A=$(systemctl show -p ActiveEnterTimestampMonotonic --value split-ssh-agent@work.service)
N=$(awk '{print int($1*1000000)}' /proc/uptime)
echo "vault: $pkg, agent service $(systemctl is-active split-ssh-agent@work.service), active for $(( (N - A) / 1000000 )) s, restarts $(systemctl show -p NRestarts --value split-ssh-agent@work.service), now $(date -u +%T)"
echo "\$ split-ssh list work"; runuser -u "$U" -- split-ssh list work
echo "\$ ps -eo label,user,comm | grep ssh-agent"; ps -eo label,user,comm | grep ssh-agent | grep -v grep
if command -v ausearch >/dev/null; then
  echo "SELinux $(getenforce); AVC denials this boot: $(ausearch -m avc -ts boot 2>/dev/null | grep -c denied)"
  ausearch -m avc -ts boot 2>/dev/null | grep denied | sed 's/^.*avc:/  avc:/; s/ pid=[0-9]*//; s/ ino=[0-9]*//' | sort | uniq -c
fi
