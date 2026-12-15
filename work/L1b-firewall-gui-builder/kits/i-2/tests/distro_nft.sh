#!/bin/sh
# Load the post-fix ruleset with the nft userspace shipped by each template
# distro (inside a rootless container's own network namespace) and show the
# bytecode for the changed rules. Each container has its own network namespace.
set -u
dir=$(cd "$(dirname "$0")" && pwd)
for img in debian:bookworm debian:trixie registry.fedoraproject.org/fedora:41 registry.fedoraproject.org/fedora:42; do
    echo "=== $img"
    case $img in
        debian*) inst='apt-get -qq update >/dev/null && apt-get -qq install -y nftables >/dev/null 2>&1' ;;
        *) inst='dnf -q -y install nftables >/dev/null 2>&1' ;;
    esac
    timeout 900 podman run --rm --cap-add NET_ADMIN \
        -v "$dir:/t:ro,Z" "$img" sh -c "$inst; nft --version; \
        nft -f /t/ruleset-post-fix.nft && echo LOAD-OK; \
        nft list chain ip6 qubes-firewall qbs-fd09-24ef-4179--a89-a; \
        nft --debug=netlink -c -f /t/l4proto-only.nft 2>&1 | grep -E 'meta load l4proto|payload load 1b @ network header \+ 6|cmp eq' | head -6"
done
