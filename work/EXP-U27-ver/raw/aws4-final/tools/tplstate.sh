#!/bin/bash
# Runs in the template clone: hashes and package state of the two files. usage: tplstate.sh LABEL
echo "--- template $(hostname) $1 $(date -u +%T): $(rpm -q qubes-core-agent-networking)"
sha256sum /usr/lib/systemd/system/qubes-network.service /usr/lib/qubes/init/network-proxy-setup.sh
ls -la /usr/lib/systemd/system/qubes-network.service /usr/lib/qubes/init/network-proxy-setup.sh
echo "rpm -V qubes-core-agent-networking: [$(rpm -V qubes-core-agent-networking | tr '\n' ' ')]"
