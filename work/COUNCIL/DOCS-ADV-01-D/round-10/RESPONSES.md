# Round 10, part D: answers (the four pages of folder 03-community-vpn-guides-leaks)

Author of the fixes: Claude Opus 5.5, written 15 December 2026, 23:40 UTC. One critic answered: GPT 6.3 Astra, two blocking points. Round 10 was the last round that the orchestrator allowed, so this part is held and is not in the published `docs.patch`. The fixes below are in the held patch `held/docs-held-A-D.patch` of the lane folder (`held/delta-round10-to-held.patch` shows them alone). No critic has reviewed them.

## Blocking points

| # | Point | Outcome |
|---|---|---|
| 1 | VPN 02: "Always restart the VPN qube after installing it, and verify with `sudo nft list table inet vpn-failclosed`" follows two installation options, and only the drop-in file creates that table. | Valid. WORKAROUNDS.md section 8, step 3 checks the systemd unit with `systemctl is-active` and the table `vpn_killswitch`. Section 21B checks `vpn-failclosed`. The old page had the same sentence after the drop-in. Fixed: "Restart the VPN qube after installing either one. Check the systemd unit as [section 8, step 3] says, and the file with `sudo nft list table inet vpn-failclosed`." The new link resolves to `../WORKAROUNDS.md#step-3-check-that-it-worked`, the first heading of that name, in section 8. |
| 2 | VPN 02: the `sys-dns` steps leave out removing the old redirect lines and the resolver on `127.0.0.1:53`, and the table check doesn't show that DNS is encrypted. | Valid. Step 2 of WORKAROUNDS.md 21A says to "remove the old `iptables` / `dnat-dns` lines from `/rw/config/rc.local`" and to "ensure your encrypting resolver listens on `127.0.0.1:53`". Its step 3 adds the `tcpdump` check in `sys-net`. Fixed: the list now opens with "The full procedure, with its packet check, is in [section 21A] of WORKAROUNDS.md.", a new step 1 names both conditions, and the verify step adds "Then repeat the `tcpdump` check of section 21A in `sys-net`: no cleartext DNS packets from the app qubes should leave it." The placement conditions for named disposables and `custom-persist` stay. |

## Non-blocking points

- VPN 01, "What to do" for #19141: now "Shut down the VPN qube first, because `reset` briefly allows all traffic. Then use the command-line method, ...". WORKAROUNDS.md section 8, step 2: "Run it with the VPN qube shut down, because `reset` briefly allows everything."
- VPN 02, "Every other result comes from ...": now "The other guide assessments come from the Linux network-namespace model or from source reading, and each section states the exact scope." Trace 45 also loaded the two reference files live (WORKAROUNDS.md section 21).
- VPN README, "The report keeps #35168 at HIGH, from the four-guide audit": now "Guide #35168 stays at HIGH, as in the four-guide audit: re-attaching the VPN qube's uplink undoes its kill switch until the VPN qube restarts." The old VPN 02 table: "Kill switch is undone when the uplink is re-attached, until the VPN qube restarts."
- The round-9 points: resolved, no change. VPN 01's view counts stay undated, as on the old page.
- Model names in the file names of linked review files: kept, because the targets must not be renamed. SUMMARY.md lists the style-check failure.
