#!/bin/bash
# usage: ci-build.sh <name> <git ref in the qubes-zfs clone>
# Runs the steps of the CI jobs r4.3:prep:sources and r4.3:build:host-fc41
# (qubes-continuous-integration r4.3/gitlab-base.yml) with CI's own scripts and builder.yml.
# Three differences from CI, all on the builder's side: podman instead of docker, through a
# podman API service started for this run; CI's qubes-builder-fedora image with
# /etc/shadow at mode 0600 instead of 0000 (this host's AppArmor profile refuses what sudo
# needs to read a mode-0000 file in a privileged container); and Ubuntu's sq 0.33 behind
# bin/sq, which maps "sq dearmor" to "sq toolbox dearmor" (the tarball signature is then
# checked with gpgv, as the builder does without sqv 1.2).
set -euo pipefail
W=$(cd "$(dirname "$0")" && pwd); name=$1; ref=$2
export PATH="$W/bin:$W/venv/bin:$PATH"
echo "### ci-build $name $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
sock=$W/podman-$name.sock; rm -f "$sock"
podman system service --time=0 "unix://$sock" & service=$!
trap 'kill $service 2>/dev/null' EXIT
until [ -S "$sock" ]; do sleep 1; done
rm -rf "$W/run-$name"; mkdir -p "$W/run-$name"
git clone -q --no-hardlinks "$W/qubes-zfs" "$W/run-$name/qubes-zfs"
git -C "$W/run-$name/qubes-zfs" checkout -q --detach "$ref"
git -C "$W/run-$name/qubes-zfs" log -1 --format='source: %H tree %T %s'
cp -a "$W/qubes-builderv2" "$W/run-$name/qubes-builder"
cd "$W/run-$name/qubes-builder"
git log -1 --format='qubes-builderv2: %H %cd' --date=iso
cp "$W"/qubes-continuous-integration/scripts/gitlab-*v2 .
cp "$W/qubes-continuous-integration/scripts/gitlab-builderv2-r4.3.yml" builder.yml
git -C "$W/qubes-continuous-integration" log -1 --format='qubes-continuous-integration: %H %cd' --date=iso
podman image inspect --format 'builder image: {{.Id}} parent {{.Parent}}' localhost/shadow0600-qubes-builder-fedora:latest
export qb_opts="-o executor:type=podman -o executor:options:base_url=unix://$sock -o executor:options:image=localhost/shadow0600-qubes-builder-fedora:latest"
./gitlab-preparev2 "$W/run-$name/qubes-zfs" "" ""
./gitlab-buildv2 "$W/run-$name/qubes-zfs" host-fc41
echo "CI-BUILD-OK $name $(date -u +%FT%TZ)"
