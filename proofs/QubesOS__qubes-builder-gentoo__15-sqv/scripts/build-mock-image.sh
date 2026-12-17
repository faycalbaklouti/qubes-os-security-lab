#!/bin/bash
# The two steps of qubes-builderv2's tools/generate-container-image.sh for
# "podman fedora-42-x86_64", with the same mock flags: mock --init (run here in
# a privileged container of the stock executor image, which ships mock,
# because this host isn't Fedora), then podman build with
# dockerfiles/fedora-mock.Dockerfile on the mock root cache.
# usage: build-mock-image.sh <builderv2 checkout> <stock image> <cache dir> <image tag> <log> <e2e dir>
set -u
B=$1
stock=$2
cache=$3
tag=$4
out=$5
E=$6
{
    echo "### builderv2: $(git -C "$B" log -1 --format='%H %s')"
    echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    podman run --rm --privileged --user root -v "$cache:/var/cache/mock" "$stock" bash -c '
        mock -r fedora-42-x86_64 --scrub=all > /dev/null 2>&1
        mock -r fedora-42-x86_64 --isolation=simple --init --no-bootstrap-chroot \
            --config-opts chroot_setup_cmd="install dnf @buildsys-build" 2>&1 | tail -5
        ls -l /var/cache/mock/fedora-42-x86_64/root_cache/'
    echo "### mock init done"
    podman build -f "$B/dockerfiles/fedora-mock.Dockerfile" -t "$tag" "$cache/fedora-42-x86_64/root_cache/" 2>&1 | grep -E '^STEP|sequoia-sqv|Error|error:|Successfully tagged|^COMMIT'
    echo "### podman build exit code: ${PIPESTATUS[0]}"
    echo "### packages in the image: $(podman run --rm "$tag" rpm -q sequoia-sqv gnupg2 fedora-release-common | tr '\n' ' ')"
    echo "### sqv on Gentoo's real Portage snapshot signature with the new key file"
    podman run --rm --user root -v "$E:$E:ro" "$tag" sqv --keyring "$E/gentoo-release.asc.20260125" -- "$E/real/portage-20261215.tar.bz2.gpgsig" "$E/real/portage-20261215.tar.bz2"
    echo "### rc=$?"
} > "$out" 2>&1
echo "MOCK_IMAGE_DONE"
