# Runs in the vault: wait until split-ssh-agent@work.service has been active for $1 seconds.
A=$(systemctl show -p ActiveEnterTimestampMonotonic --value split-ssh-agent@work.service)
while [ $(( $(awk '{print int($1*1000000)}' /proc/uptime) - A )) -lt $(( $1 * 1000000 )) ]; do sleep 1; done
