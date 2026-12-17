#!/bin/bash
# Rebuild the two images of the 16 Dec runs: the CI image (GitLab's qubesos-ci
# plus the jobs' before_script packages) and the Fedora 41 RPM build image.
set -u
cd "$(dirname "$0")"
echo "### $(date -u +%FT%TZ) build images on $(hostname) as $(id -un)"
podman build -q -t localhost/cac-ci:f45 -f Containerfile . 2>&1 | tail -5; echo "ci image exit ${PIPESTATUS[0]}"
podman build -q -t localhost/f41-build -f Containerfile.f41build . 2>&1 | tail -5; echo "f41 image exit ${PIPESTATUS[0]}"
podman images --format '{{.Repository}}:{{.Tag}} {{.ID}} {{.Size}}' | grep cac
echo "### done $(date -u +%FT%TZ)"
