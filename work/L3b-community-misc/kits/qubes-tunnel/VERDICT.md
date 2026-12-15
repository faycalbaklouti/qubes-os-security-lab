# QubesOS-contrib/qubes-tunnel: iptables-only (fails closed on R4.2+), OpenVPN profile filter gaps

Recommendation: DO_NOT_SEND. Reasons: (1) the R4.2+ breakage is already known in the project qubes-tunnel was forked from, with open nftables PRs there; (2) the fix is a port, not a small patch, and it would land on a contrib package that is not built for R4.3 and has had no commits since 2023, adding review load on the same Qubes maintainers who asked us not to send minor PRs; (3) the unpatched package fails closed (0 packets leak), so users are not exposed, it just doesn't work.

## Facts
- Upstream `https://github.com/QubesOS-contrib/qubes-tunnel`, `master` `30854921e7d44b871a92f2c17bc90616a7a47956` (2023-07-26, v1.4.6). Unchanged since the audit. 11 PRs, all closed; 0 open issues.
- Still iptables-only: `tunnel-restrict-firewall` and `qtunnel-connect` use `iptables`/`ip6tables` chains (`PR-QBS`, `QBS-FORWARD`) that Qubes R4.2+ (nftables) no longer has. Advisory 57 row 3 measured fail-closed behaviour in a 4-namespace model.
- Known elsewhere: `tasket/Qubes-vpn-support` (the origin of qubes-tunnel) issue #72 "Qubes-vpn-support broken in Qubes R4.2" (2023-06) and PRs #71 / #76 "nftables" (open since 2023). `QubesOS/qubes-issues#3503` "[Contribution] qubes-tunnel" is open; #7512 (4.1 breakage) closed.
- Availability: contrib testing for Fedora 37-38 and Debian 11/12 (R4.1/4.2); not published for R4.3.

## Profile filter
The OpenVPN profile filter misses some directive spellings (`--option`, quotes, BOM, `setenv opt`, `providers`/`pkcs11-providers` paths). The attacker would be a VPN provider whose `.ovpn` the user imports, gaining root in the VPN qube. The filter is a `grep -Ev` denylist (`qtunnel-setup` line 70), so it is best-effort by construction; the README does not promise more. The patch for this part only makes sense together with the nftables port, since the package does not work on current Qubes.

## If the judge wants something sent
A comment on `tasket/Qubes-vpn-support#72` or `QubesOS/qubes-issues#3503` noting that qubes-tunnel has the same nftables problem would be the lowest-cost option. Lane L3a covers the tasket VPN repos, so coordinate there. No text prepared here.
