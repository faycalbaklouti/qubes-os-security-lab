#!/bin/bash
# CI job r4.3:install:host-fc41, by hand: the command gitlab-installv2 runs in CI's host-fc41 image, with podman.
set -u
img=registry.gitlab.com/qubesos/docker-images/host-fc41:latest
podman pull -q "$img" >/dev/null
echo "image: $img $(podman image inspect --format '{{.Id}}' "$img")"
for n in mainstock mainrev r43stock r43rev; do
    echo "######## $n"
    podman run --rm -v /srv/lanes/RESUBMIT-CODE-qubes-release/ctest/rpm/$n:/repository:ro,Z "$img" bash -c "set -o pipefail; sed -i -e 's/4\\.[0-9]/4.3/g ' /etc/yum.repos.d/qubes.repo && dnf -y --refresh update >/dev/null && dnf -y install --allowerasing /repository/*.rpm 2>&1 | grep -v -E \"^ *[0-9]+/[0-9]+ |^ *[0-9.]+ [KM]iB\"; echo dnf-exit: \${PIPESTATUS[0]}; rpm -q qubes-release qubes-release-notes"
done
