#!/bin/bash
cd /srv/qubes-lab/repos/qubes-core-agent-linux || exit 1
for c in 28b95535 bd485422; do echo "######## $c"; git show $c --format='%H %cI %an %s' -- network/qubes-iptables | grep -E "^[0-9a-f]{40}|^[-+].*(start |ipt|ip6tables|ipv6)" | head -30; done
git tag --contains bd485422 | grep -E "^v4\.[0-9]+\.[0-9]+$" | sort -V | head -3
git tag --contains 28b95535 | grep -E "^v4\.[0-9]+\.[0-9]+$" | sort -V | head -3
