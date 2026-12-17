#!/bin/bash
# Builds qubes-builder-fedora from a qubes-builderv2 checkout, the way GitLab
# QubesOS/docker-images does: podman build -f dockerfiles/fedora.Dockerfile
# with the dockerfiles directory as context.
# usage: build-image.sh <builderv2 checkout> <image tag> <log file>
set -u
B=$1
tag=$2
out=$3
{
    echo "### builderv2: $(git -C "$B" log -1 --format='%H %s')"
    echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "### $(podman --version)"
    podman build --pull=missing -f "$B/dockerfiles/fedora.Dockerfile" -t "$tag" "$B/dockerfiles"
    echo "### podman build exit code: $?"
    echo "### packages in the image: $(podman run --rm "$tag" rpm -q sequoia-sqv gnupg2 | tr '\n' ' ')"
    echo "### sqv in the image: $(podman run --rm "$tag" sh -c 'command -v sqv && sqv --version' 2>&1 | tr '\n' ' ')"
} > "$out" 2>&1
echo "BUILD_DONE $tag"
