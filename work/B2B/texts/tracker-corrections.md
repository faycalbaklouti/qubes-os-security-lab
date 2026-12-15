# Proposed tracker corrections from lane B2B (12 Dec, bare-metal runs)

## Advisory 24 (`24-MEDIUM-OPTIN-ipv6-nexthdr-padn-firewall-bypass.md`)
- **Contradicted claim:** "An unprivileged process inside an IPv6-enabled qube can attach an 8-byte PadN ... via setsockopt(IPPROTO_IPV6, IPV6_DSTOPTS, ...)". Live run: as uid 1000 the call fails with `PermissionError: [Errno 1] Operation not permitted` (Linux requires CAP_NET_RAW for IPV6_DSTOPTS). Replace "unprivileged process" / "Trigger payload (unprivileged socket ...)" with "root (CAP_NET_RAW) inside the qube, available through passwordless sudo in a default AppVM".
- **Upgrade evidence:** "not executed on an IPv6-enabled live sys-firewall VM" is now outdated: live before/after on bare-metal Qubes 4.3.2: proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn (tracker eca0ef86). Stock passes 4 PadN packets past `drop proto=udp` / `drop proto=tcp dstports=80`; patched 0.
- **Add:** the same mismatch makes allow rules (`accept proto=udp dstports=N`) drop PadN packets on stock (shown live).
- Still not upstream: `main` 573c5c05 emits `ip6 nexthdr`. Severity: MEDIUM label looks high given root-in-qube + opt-in IPv6 + blacklist rules; leave to the priority judge.

## Advisory 05 (`05-LOW-qubes-firewall-stop-and-restart-ip-leak.md`)
- "The patch has not been installed in the live lab. The live capture above demonstrates the workaround, not the patch." is outdated: the stop/start commit (firewall.py + test_firewall.py only; the separate `test_firewall_leaks.py` was dropped so no spec change is needed) was built as an RPM and tested live: proofs/QubesOS__qubes-issues__11352 (tracker b9d14f2f). Stock: 6 packets after stop, 8 during 5 restarts; patched: 0 and 0; accept/drop regression fine.
- The restart leak, previously "9 packets", reproduced as 8 packets on bare metal.
- Side finding (no security impact): on stock, a crash + `Restart=on-failure` duplicates the base forward rules and every `jump` in the existing tables; the patch's atomic `init()` avoids this.

## Item 1 (`qubes-issues#11379`, usb-proxy#65)
- Inventory evidence tier for 02/50;02/61 can move from "harness or unit only" to "bare-metal live": proofs/QubesOS__qubes-app-linux-usb-proxy__65 (tracker 38045720).
