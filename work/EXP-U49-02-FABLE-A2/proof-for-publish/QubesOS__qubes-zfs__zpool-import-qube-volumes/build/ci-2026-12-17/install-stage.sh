#!/bin/bash
# usage: install-stage.sh <name> <artifacts/repository dir>
# Runs the steps of the CI job r4.3:install:host-fc41 (qubes-continuous-integration
# r4.3/gitlab-base.yml, .r4.3_components_install) with CI's own gitlab-installv2 script and
# the current qubes-builderv2 main for the qubesbuilder module. Two differences from CI: the
# docker API is the podman service behind /var/run/docker.sock on this host, and CI's
# host-fc41 image has /etc/shadow at mode 0600 instead of 0000 (Containerfile.host-fc41), so
# that the sudo calls the executor runs before dnf work here as they do in CI.
set -euo pipefail
W=$(cd "$(dirname "$0")" && pwd); name=$1; repo=$2
export PATH="$W/venv/bin:$PATH"
echo "### install-stage $name $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
B="$W/install-$name/qubes-builder"
rm -rf "$W/install-$name"; mkdir -p "$W/install-$name"
cp -a "$W/qubes-builderv2" "$B"
cp "$W"/qubes-continuous-integration/scripts/gitlab-*v2 "$B/"
git -C "$B" log -1 --format='qubes-builderv2: %H %cd' --date=iso
git -C "$W/qubes-continuous-integration" log -1 --format='qubes-continuous-integration: %H %cd' --date=iso
mkdir -p "$B/artifacts"
cp -a "$repo" "$B/artifacts/repository"
echo "packages:"; find "$B/artifacts/repository" -name '*.rpm' -printf '%f\n' | sort
# the job's before_script: docker pull + docker tag
img=registry.gitlab.com/qubesos/docker-images/host-fc41:latest
podman pull -q "$img"
podman image inspect --format 'image: {{.Id}} {{.Digest}} created {{.Created}}' "$img"
podman build -q -t localhost/shadow0600-host-fc41:latest -f "$W/Containerfile.host-fc41" "$W"
podman tag localhost/shadow0600-host-fc41:latest host-fc41:latest
podman image inspect --format 'run image: {{.Id}} parent {{.Parent}}' host-fc41:latest
export PYTHONPATH="${PYTHONPATH:-}:$B"
# the job's script
python3 "$B/gitlab-installv2" "$B/artifacts/repository" 4.3 host-fc41
echo "INSTALL-STAGE-OK $name $(date -u +%FT%TZ)"
