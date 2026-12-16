#!/bin/bash
# usage: ci-build.sh <name> <git ref>
# Runs this repository's CI jobs r4.3:prep:sources and r4.3:build:host-fc41
# (qubes-continuous-integration r4.3/gitlab-base.yml, included by .gitlab-ci.yml on main and release4.3)
# with CI's own scripts and builder.yml. Two differences from CI: podman instead of docker, through a
# podman API service started for the run, and CI's qubes-builder-fedora image with /etc/shadow at mode
# 0600 instead of 0000 (this host's AppArmor profile for unix_chkpwd refuses the capability that reading
# a mode-0000 file needs inside the builder's privileged containers, so sudo fails with the unchanged image).
set -euo pipefail
Q=$(cd "$(dirname "$0")" && pwd); name=$1; ref=$2
SRC=/work/work/qubes-qubes-release
export PATH="$Q/venv/bin:$Q/bin:$PATH"
echo "host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
sock=$Q/podman-$name.sock; rm -f "$sock"
podman system service --time=0 "unix://$sock" & service=$!
trap 'kill $service 2>/dev/null' EXIT
until [ -S "$sock" ]; do sleep 1; done
rm -rf "$Q/run-$name"; mkdir -p "$Q/run-$name"
git clone -q "$SRC" "$Q/run-$name/qubes-qubes-release"
git -C "$Q/run-$name/qubes-qubes-release" checkout -q "$ref"
git -C "$Q/run-$name/qubes-qubes-release" log -1 --format='source: %H tree %T %s'
cp -a "$Q/qubes-builderv2" "$Q/run-$name/qubes-builder"
cd "$Q/run-$name/qubes-builder"
git log -1 --format='qubes-builderv2: %h %ad' --date=short
cp "$Q"/qubes-continuous-integration/scripts/gitlab-*v2 .
cp "$Q/qubes-continuous-integration/scripts/gitlab-builderv2-r4.3.yml" builder.yml
git -C "$Q/qubes-continuous-integration" log -1 --format='qubes-continuous-integration: %h %ad' --date=short
export qb_opts="-o executor:type=podman -o executor:options:base_url=unix://$sock -o executor:options:image=localhost/qubes-builder-fedora-ci:latest"
./gitlab-preparev2 "$Q/run-$name/qubes-qubes-release" "" ""
./gitlab-buildv2 "$Q/run-$name/qubes-qubes-release" host-fc41
echo "CI-BUILD-OK $name"
