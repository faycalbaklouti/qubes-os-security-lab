# Round 7, part D: answers (folder 03-community-vpn-guides-leaks)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 21:10 to 22:30 UTC. Gemini 4 Carbon timed out.

## Blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| 1 | GPT 6.3 Astra and Gemini 4 Neon | VPN 03 and the README say that Trace 28 verified the `iifgroup 1` patch live against the dummy tunnel. | Fixed on both pages. VPN 03 row: "[Trace 28] shows the IPv4 `iifgroup 1` drop rule of the same patch loaded in the forward chain of a test net qube, with its counter at 0. The trace has no traffic test of that rule." The sentence below it now says: "The packet results of the candidate come from the namespace tests." README: "[Trace 28] shows its IPv4 `iifgroup 1` rule loaded on Qubes OS 4.3.2, without a traffic test of that rule." Trace 28 lines 11 to 24 print `table ip qubes` with `iifgroup 1 counter packets 0 bytes 0 drop`, and its traffic tests are for #11318, #11319 and #11321 only. |
| 2 | GPT 6.3 Astra | VPN 02, "Live for three posts, Trace 45. Model for five posts." | Fixed: "Three posts live in Trace 45 and in the model. Five more posts in the model only." (e5 coverage ledger rows 1, 2 and 4; the page's own model list has posts #21, #57, #92, #94 and #165 of #13749.) |
| 3 | Gemini 4 Neon | VPN 02, "The guides with live captures, #3354 and posts ... of #13749, also ran in the model. It covers ..." excludes #35168 and #19141 from the live set, and "It" skips back. | Fixed: "Of the guides with live captures, #3354 and posts #1, #17 and #119 of #13749 also ran in the model. The model also covers these guides without a live capture:". |

## Non-blocking points

- GPT, VPN 03, the forwarding that #705 still allows: now "from downstream qubes, from NetworkManager hotspots and from local bridges in group 0. An explicit `custom-forward` rule can allow more." The #705 proof shows `iifgroup { 2, 3 } accept` and `iifgroup "default" meta iifkind "bridge" accept`.
- GPT, VPN 03, `docker -p`: now "With the change, inbound `docker -p` port forwards from an uplink need a `custom-forward` rule, as the pull request states. That case was not run."
- Neon, VPN 03, the container bridge: now "Downstream qubes, a hotspot and outgoing traffic from a container bridge still forwarded." (#705 proof: container on `br-l4` to uplink 4/4 before and after; uplink to `br-l4` 4/4 then 0/4).
- GPT, VPN 01, "Otherwise the strongest of the four": partly accepted. The assessment is from the published page, so it stays, now with its reason: "Otherwise it is the strongest of the four: it also sets dom0 firewall rules that allow only the VPN server." The guide's own section on the same page says "The guide also sets dom0 firewall rules that allow only the VPN server."
- GPT and Neon, README, "They have leaked packets ...": now "The captures show leaked packets before the fix and none with the fail-closed kill switch."
- GPT and Neon, README, the two exceptions: now "The results in this section come from models in containers or Linux network namespaces, with two exceptions. The WireGuard gateway also had one live test." The two audio sentences follow unchanged.
- GPT, README, "ranked by views": now "selected by view count".
- Neon, README, two parentheticals: now "The `sys-dns` guide #13749 and the OpenVPN guide #3354 each have a MEDIUM leak in live captures."
- Neon, README, "files all of that under": now "classifies all of that as".
- Neon, VPN 02, "However,": now "But".
- Neon, VPN 02, the model line: it now names the reviewers of all three passes ("reviews by Claude Fable 5.2 in all three passes and by Gemini 4 Carbon in the second and third") and links the first-pass review, the second-pass ledger and the ledgers folder.
- GPT, VPN 01 and VPN 02, model names in linked file names: the file names can't change without breaking published links. The style check fails on them, and this is recorded in SUMMARY.md.
- CHOICE: agreed.
