#!/bin/bash
# The Qubes executor package list of the patched qubes-builderv2 in a Fedora 43
# container (builderv2's ansible default for the executor template is
# fedora-43-xfce): a dry-run install of the whole list, then sqv from it on
# Gentoo's real Portage snapshot signature with the new key file.
# usage: executor-list-check.sh <patched builderv2 checkout> <e2e dir>
set -u
B=$1
E=$2
echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "### list: $(git -C "$B" log -1 --format='%h %s') dependencies-fedora-qubes-executor.txt, $(grep -c . "$B/dependencies-fedora-qubes-executor.txt") packages"
podman run --rm --user root -v "$B:$B:ro" -v "$E:$E:ro" docker.io/library/fedora:43 bash -c '
    cat /etc/fedora-release
    echo "### dnf install --assumeno of the whole list"
    dnf install --assumeno $(cat '"$B"'/dependencies-fedora-qubes-executor.txt) > /tmp/dry.log 2>&1
    echo "dnf exit code: $? (1 is expected: --assumeno stops before the install)"
    grep -E "sequoia-sqv|No match|Failed to resolve|^Transaction Summary|Installing:|Operation aborted" /tmp/dry.log | sed "s/  */ /g"
    grep -c -E "^ [a-z0-9]" /tmp/dry.log | sed "s/^/package lines in the transaction: /"
    echo "### sqv from the list"
    dnf install -q -y sequoia-sqv > /dev/null 2>&1
    rpm -q sequoia-sqv
    sqv --keyring '"$E"'/gentoo-release.asc.20260125 -- '"$E"'/real/portage-20261215.tar.bz2.gpgsig '"$E"'/real/portage-20261215.tar.bz2
    echo "rc=$?"'
