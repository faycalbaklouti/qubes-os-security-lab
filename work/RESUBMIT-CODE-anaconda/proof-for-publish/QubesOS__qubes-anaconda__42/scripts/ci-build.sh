#!/bin/bash
# usage: ci-build.sh <name> <branch>
# Runs the steps of this repository's CI jobs r4.3:prep:sources and r4.3:build:host-fc41
# (qubes-continuous-integration r4.3/gitlab-base.yml) with their own scripts and builder.yml.
# Two differences from CI. The builder's container executor is podman here instead of docker, through a
# podman API service started for this run (the host's own service has no init helper for --init
# containers). And the container image is a copy of CI's qubes-builder-fedora image in which /etc/shadow
# has mode 0600 instead of 0000 (img/Containerfile): the builder runs privileged containers, and in those
# this host's AppArmor profile for unix_chkpwd refuses the capability that reading a mode-0000 file
# needs, so every sudo call of the builder failed with the unchanged image (first attempt, kept in
# ci-build-<name>.attempt1.log).
set -euo pipefail
Q=$(cd "$(dirname "$0")" && pwd); name=$1; branch=$2
export PATH="$Q/venv/bin:$Q/bin:$PATH"
sock=$Q/podman-$name.sock; rm -f "$sock"
podman system service --time=0 "unix://$sock" & service=$!
trap 'kill $service 2>/dev/null' EXIT
until [ -S "$sock" ]; do sleep 1; done
rm -rf "$Q/run-$name"; mkdir -p "$Q/run-$name"
git clone -q --branch "$branch" --single-branch "$Q/../qubes-anaconda" "$Q/run-$name/qubes-anaconda"
git -C "$Q/run-$name/qubes-anaconda" log -1 --format='source: %H tree %T %s'
cp -a "$Q/qubes-builderv2" "$Q/run-$name/qubes-builder"
cd "$Q/run-$name/qubes-builder"
git log -1 --format='qubes-builderv2: %h %ad' --date=short
cp "$Q"/qubes-continuous-integration/scripts/gitlab-*v2 .
cp "$Q/qubes-continuous-integration/scripts/gitlab-builderv2-r4.3.yml" builder.yml
git -C "$Q/qubes-continuous-integration" log -1 --format='qubes-continuous-integration: %h %ad' --date=short
export qb_opts="-o executor:type=podman -o executor:options:base_url=unix://$sock -o executor:options:image=localhost/qubes-builder-fedora:latest"
./gitlab-preparev2 "$Q/run-$name/qubes-anaconda" "" ""
./gitlab-buildv2 "$Q/run-$name/qubes-anaconda" host-fc41
echo "CI-BUILD-OK $name"
