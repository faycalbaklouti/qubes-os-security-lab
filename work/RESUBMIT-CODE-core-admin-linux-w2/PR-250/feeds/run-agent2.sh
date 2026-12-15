#!/bin/bash
# usage (inside the container): run-agent2.sh fedora|debian ; sets up pending updates like an outdated template, then runs vmupdate's agent entrypoint
set -u
case $1 in
  fedora)
    dnf install -y -q python3-libdnf5 >/out/prep.log 2>&1
    dnf --repo=fedora install -y firefox git-core vim-enhanced >>/out/prep.log 2>&1
    printf '### QUBES BEGIN ###\n### QUBES END ###\n' >> /etc/dnf/dnf.conf
    mkdir -p /etc/qubes-rpc
    rpm -qa | wc -l > /out/pkgs-before.txt ;;
  debian)
    (apt-get update -q && DEBIAN_FRONTEND=noninteractive apt-get install -y -q --no-upgrade python3-apt) >/out/prep.log 2>&1
    dpkg -l | grep -c '^ii' > /out/pkgs-before.txt ;;
esac
mkdir -p /var/log/qubes
cd /agent
date -u +%FT%T.%3NZ > /out/start.txt
python3 entrypoint.py --log DEBUG > /out/stdout.txt 2> /out/stderr.txt
echo "agent exit=$?" > /out/exit.txt
date -u +%FT%T.%3NZ >> /out/start.txt
