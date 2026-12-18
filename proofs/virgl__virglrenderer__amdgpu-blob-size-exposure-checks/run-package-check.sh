#!/bin/bash
# Runs check-in-container.sh in one container per distribution and writes package-check.log.
cd "$(dirname "$0")"
{
  date -u +%FT%TZ
  podman --version
  for spec in "arch docker.io/library/archlinux:latest" "fedora registry.fedoraproject.org/fedora:latest" "debian docker.io/library/debian:sid" "debian docker.io/library/debian:13"; do
    set -- $spec
    echo "===== $2"
    podman image inspect --format 'image digest: {{.Digest}}' "$2" 2>/dev/null || true
    timeout 600 podman run --rm -v "$PWD/check-in-container.sh:/check.sh:ro" "$2" sh /check.sh "$1" 2>&1
  done
} > package-check.log 2>&1
