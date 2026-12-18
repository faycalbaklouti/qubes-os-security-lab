# Runs in the vault as root: an audit exec watch on the two helper scripts, installed before the boot hook
# (20- sorts before 30-), so the records show which SELinux domain ran each of them at boot.
if command -v auditctl >/dev/null; then
  mkdir -p /rw/config/rc.local.d
  printf '#!/bin/sh\nauditctl -w /usr/lib/split-ssh/load-keys -p x -k rvss\nauditctl -w /usr/lib/split-ssh/start-agent -p x -k rvss\n' > /rw/config/rc.local.d/20-rvss-audit.rc
  chmod 0755 /rw/config/rc.local.d/20-rvss-audit.rc
  echo "audit exec watch installed: $(cat /rw/config/rc.local.d/20-rvss-audit.rc | tail -2 | tr '\n' ';')"
else
  echo "no auditctl in this template"
fi
