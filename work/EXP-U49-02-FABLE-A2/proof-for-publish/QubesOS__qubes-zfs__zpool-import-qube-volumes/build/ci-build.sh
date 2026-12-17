#!/bin/bash
# usage: ci-build.sh <name> <git ref in the qubes-zfs checkout>
# Runs the steps of this repository's CI jobs r4.3:prep:sources and r4.3:build:host-fc41
# (qubes-continuous-integration r4.3/gitlab-base.yml) with their own scripts and builder.yml:
# ./qb -c zfs package fetch, then ./qb -c zfs -d host-fc41 package build (prep and build stages).
# Three differences from CI, all on the builder's side: the container executor is podman instead of
# docker, through a podman API service started for this run; the container image is CI's
# qubes-builder-fedora image with /etc/shadow at mode 0600 instead of 0000 (this host's AppArmor
# profile refuses what sudo needs to read a mode-0000 file in a privileged container); and the
# host's sq is Ubuntu's 0.33 behind bin/sq, which maps "sq dearmor" to "sq toolbox dearmor"
# (the builder then checks the tarball signature with gpgv, as it does without sqv 1.2).
set -euo pipefail
Q=$(cd "$(dirname "$0")" && pwd); name=$1; ref=$2
SRC=<qubes-zfs checkout>
export PATH="$Q/venv/bin:$Q/bin:$PATH"
echo "### ci-build $name $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "host tools: $(sq version 2>&1 | head -1), $(gpgv --version | head -1), $(podman --version)"
sock=$Q/podman-$name.sock; rm -f "$sock"
podman system service --time=0 "unix://$sock" & service=$!
trap 'kill $service 2>/dev/null' EXIT
until [ -S "$sock" ]; do sleep 1; done
rm -rf "$Q/run-$name"; mkdir -p "$Q/run-$name"
git clone -q --no-hardlinks "$SRC" "$Q/run-$name/qubes-zfs"
git -C "$Q/run-$name/qubes-zfs" checkout -q --detach "$ref"
git -C "$Q/run-$name/qubes-zfs" log -1 --format='source: %H tree %T %s'
cp -a "$Q/qubes-builderv2" "$Q/run-$name/qubes-builder"
cd "$Q/run-$name/qubes-builder"
git log -1 --format='qubes-builderv2: %h %ad' --date=short
cp "$Q"/qubes-continuous-integration/scripts/gitlab-*v2 .
cp "$Q/qubes-continuous-integration/scripts/gitlab-builderv2-r4.3.yml" builder.yml
git -C "$Q/qubes-continuous-integration" log -1 --format='qubes-continuous-integration: %h %ad' --date=short
export qb_opts="-o executor:type=podman -o executor:options:base_url=unix://$sock -o executor:options:image=localhost/qubes-builder-fedora:latest"
./gitlab-preparev2 "$Q/run-$name/qubes-zfs" "" ""
./gitlab-buildv2 "$Q/run-$name/qubes-zfs" host-fc41
echo "CI-BUILD-OK $name $(date -u +%FT%TZ)"
