A qube with IPv6 off (the default) loads the IPv6-enabled rules instead of qubes-ipv6-disabled.nft. It therefore accepts upstream Router Advertisements and takes a global IPv6 address and a default route from them. Since the switch to nftables, `start()` in network/qubes-iptables is called with "ipv6". The check for IPv6 off still compares against "ip6tables".

This PR compares against "ipv6", so the disabled rules load again. The disabled rules retain two behaviours from the enabled rules:
- They accept established and related input so IPv6 connections the qube opens, including over a VPN, still get replies.
- They declare the custom-input and custom-forward chains of table ip6 qubes, so users can still add rules there. Nothing jumps to these chains while IPv6 is off.

qubes-ipv6.nft removes any existing qbs-filter table so its drop policy doesn't survive enabling IPv6. A separate unit test commit checks which rules qubes-iptables loads with and without the IPv6 QubesDB keys.

The pre-nftables disabled rules did not accept established input. If you prefer strict blocking, I'll drop that line.

[collapsed: Testing and verification]

[collapsed: Net qube with IPv6 off, official package, after the advertisements]

[collapsed: Net qube with IPv6 off, with the fix]

Fixes QubesOS/qubes-issues#11375

Written with AI assistance: AI models found the bug in an automated audit, wrote the fix, the test and this description, and ran the live tests on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.
