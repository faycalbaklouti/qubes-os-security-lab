#!/bin/bash
# EXP-U28-ver finding 02: a non-Qubes GNU/Linux system for the emergency procedure: Debian 13 with the distribution's scrypt (the page: "If your distribution has scrypt packaged (e.g., Debian)")
set -u
W=/srv/qubes-lab/runs/EXP-U28-ver/restore; mkdir -p $W; cd $W
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
cat > Containerfile <<'EOF'
FROM docker.io/library/debian:13
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends scrypt xmlstarlet gzip tar findutils coreutils e2fsprogs python3 diffutils > /dev/null && rm -rf /var/lib/apt/lists/*
EOF
podman build -q -t u28v-restore -f Containerfile . 2>&1 | tail -2
podman run --rm u28v-restore sh -c '. /etc/os-release; echo "$PRETTY_NAME"; dpkg-query -W scrypt xmlstarlet gzip tar e2fsprogs; scrypt --version; bash --version | head -1'
echo "[[IMG-END $(date -u +%FT%TZ)]]"
