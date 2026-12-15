#!/bin/bash
# EXP-U27-ver: is the code under claim the same in the shipped tags and on current upstream main?
V=/srv/qubes-lab/runs/completion-20261212/EXP-U27-ver
exec > $V/logs/source-identity.log 2>&1
echo "== $(date -u +%FT%TZ) $(hostname)"
cd $V/src/qubes-core-admin
echo "qubes-core-admin origin/main $(git rev-parse origin/main); tag v4.3.53 $(git rev-parse v4.3.53^{commit}); tag v4.3.55 $(git rev-parse v4.3.55^{commit})"
for f in qubes/firewall.py qubes/api/internal.py qubes/vm/mix/net.py; do
  echo "$f: v4.3.53 $(git rev-parse v4.3.53:$f) main $(git rev-parse origin/main:$f) $(git show v4.3.53:$f | sha256sum | cut -c1-64) $(git show origin/main:$f | sha256sum | cut -c1-64)"
done
git diff --stat v4.3.53 origin/main -- qubes/firewall.py qubes/api/internal.py qubes/vm/mix/net.py
echo "--- internal.py diff v4.3.53..main (if any)"
git diff v4.3.53 origin/main -- qubes/api/internal.py | head -80
cd $V/src/qubes-core-agent-linux
echo "qubes-core-agent-linux origin/main $(git rev-parse origin/main); tag v4.3.48 $(git rev-parse v4.3.48^{commit})"
for f in vm-systemd/qubes-network.service vm-systemd/qubes-firewall.service vm-systemd/network-proxy-setup.sh vm-systemd/network-proxy-stop.sh qubesagent/firewall.py network/qubes-ipv4.nft; do
  echo "$f: v4.3.48 $(git rev-parse v4.3.48:$f) main $(git rev-parse origin/main:$f) sha256(main) $(git show origin/main:$f | sha256sum | cut -c1-64)"
done
git log --oneline v4.3.48..origin/main | head -20
