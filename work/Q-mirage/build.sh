#!/bin/bash
# Reproducible build with the project Dockerfile image (same image the C1/C2 reviewers used).
# Usage: build.sh <dir-name-under-lane>
L=/srv/qubes-lab/runs/completion-20261212/Q-mirage
T=$L/$1
echo "start $(date -u +%FT%TZ) image $(podman image inspect --format "{{.Id}}" localhost/verify-fable-e3-mirage-builder)"
timeout 5400 podman run --rm -i --name "q-mirage-$1" -v "$T":/tmp/orb-build localhost/verify-fable-e3-mirage-builder
echo "build rc=$?"
cd "$T" && sha256sum dist/qubes-firewall.xen
echo "end $(date -u +%FT%TZ)"
