#!/bin/bash
# Runs in the firewall qube: kill the qubes-firewall daemon without letting it clean up (a crash after start)
pid=$(systemctl show -p MainPID --value qubes-firewall)
echo "killing qubes-firewall main pid $pid"; kill -9 "$pid"
