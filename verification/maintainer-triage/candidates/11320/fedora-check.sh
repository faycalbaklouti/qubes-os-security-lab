#!/bin/bash
# Runs inside a Fedora container (nftables 1.1.x) with its own empty netns.
# Checks the .nft files with Fedora's nft and that qubes-setup-dnat-to-ns
# detects unchanged rules (exit 100) with Fedora's nft output format.
set -u
status=0
export PYTHONPATH=/w/stubs PYTHONDONTWRITEBYTECODE=1
. /etc/os-release
echo "## $PRETTY_NAME; $(nft --version); $(rpm -q nftables python3)"
for tree in pre-main pre-r43 post-main post-r43; do
    S=/w/$tree/network
    echo "=== $tree"
    nft flush ruleset
    for f in qubes-ipv4.nft qubes-ipv6.nft qubes-antispoof.nft; do
        nft -c -f "$S/$f" && echo "nft -c $f OK" || status=1
    done
    nft -f "$S/qubes-ipv4.nft" && nft -f "$S/qubes-ipv6.nft" || status=1
    nft list chain ip qubes forward
    nft list chain ip6 qubes forward
    for dns in 10.200.0.53 ""; do
        export QUBES_TEST_DNS="$dns"
        python3 "$S/qubes-setup-dnat-to-ns" 2>/dev/null; rc1=$?
        python3 "$S/qubes-setup-dnat-to-ns"; rc2=$?
        echo "dns='$dns' first rc=$rc1 second rc=$rc2"
        [ "$rc1" -eq 0 ] && [ "$rc2" -eq 100 ] || { echo "IDEMPOTENCE FAIL"; status=1; }
        nft list chain ip qubes dnat-dns
    done
done
echo "fedora status=$status"
exit "$status"
