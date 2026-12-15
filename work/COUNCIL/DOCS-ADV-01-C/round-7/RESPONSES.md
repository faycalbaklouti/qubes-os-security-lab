# Round 7, part C: answers (07-MEDIUM, 08-MEDIUM, README of folder 01)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 21:10 to 22:30 UTC. Gemini 4 Carbon timed out.

## Blocking point

| # | Critic | Point | Outcome |
|---|---|---|---|
| 1 | GPT 6.3 Astra | 08-MEDIUM self-check: "A qube is protected if ..." although the loop reads only the default of dom0, and a configured value need not match the running daemon. | Fixed. "For a qube whose interface qube is dom0, the workaround is configured if its own line says `disabled`. It is also configured if the line says "not set" and the global default, printed first, is `disabled`. The check reads only the default of dom0. For a qube with another interface qube, check the default of that interface qube instead. A configured value applies from the next start of the qube's GUI daemon. "Check the workaround" below shows the value that the running daemon uses." Trace 52, run (c), is the inheritance from dom0 after a restart, as the page already says. |

## Non-blocking points

- GPT, 07-MEDIUM lead: now "A compromised qube can keep some connections open after you tighten its firewall."
- GPT, 07-MEDIUM, the three round-6 fixes: kept.
- GPT and Neon, 08-MEDIUM, "GUI qube" in prose: now "interface qube" in all three places (lines 11, 21 and the "Who can trigger it" row), as on 02-HIGH and in QSB-128. The comments inside the verbatim blocks stay unchanged.
- GPT, 08-MEDIUM, the test qube name: the table now says "Trace 42 and its screenshots call it `t42-gui-vm`". The fold says "Inside it, root stopped ...". The name stays only where the page quotes the title-bar text of the screenshots.
- GPT and Neon, 08-MEDIUM, the reviewer introduction: now "Two reviewers from different model families assessed this issue independently. The model line at the end names them as the first and the second reviewer." and "On 8 December 2026 both reviewed its placement, working independently on ...".
- GPT, README, "three bulletins that cover reports of this audit": now "three bulletins that cover the reports in this table". "listed below" would not fit, because the table also has QSB-127 for a report in folder 02.
- GPT, all three pages: kept as is.
- Neon, 07-MEDIUM, "String comparisons can give the wrong result when the numbers have different numbers of digits": now "Compared as strings, port numbers of different lengths can sort in the wrong order." "can" stays, because not every pair of different lengths compares wrongly (round 6).
- Neon, 07-MEDIUM, heavy subject on the IPv6 patch: now "A related finding needs opt-in IPv6. It has its own patch, `h12-04-qubes-core-agent-linux-ipv6-l4proto`, in the patch index."
- Neon, 07-MEDIUM, "Unpatched bugs can let unwanted network packets through. They are in ...": now "The analysis covers bugs in the firewall, in `conntrack`, in IPv6 RDNSS and in the VPN kill switch. Unpatched, they can let unwanted network packets through." The same paragraph on VPN 01, VPN 03 and RETRACTED-06 got the same fix.
- Neon, 07-MEDIUM, ICMPv6 has no evidence row: added to the row "ICMPv6, GRE and 6in4 flows, and DNS flows behind `dnat-dns` | Source analysis and unit tests. Not shown live." `reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py` has "TEST C2B: conntrack_get_connections() skips ICMP/ICMPv6/GRE/6in4", and the 11321 patch adds `icmpv6` unit tests.
- Neon, light verbs: 07-MEDIUM "Compared as strings, these port numbers sort in the wrong order:" and "records the runs"; README "records the runs" (three places) and "record the full provenance".
- Neon, 08-MEDIUM spelling: "labeled" and "judgment".
- Neon, 08-MEDIUM cleft: now "Only a band 9 pixels high stayed visible in the qube's color, across the full width of the window."
- Neon, README identifier density and heavy subjects: fixed in the sentences on the gui-daemon repositories, the microphone (subject), the 11317 patches ("`11317a` to `11317d`"), the C defects and the 00c upstream paragraph. The branch list item (`release4.3`, `v4.3.20`, `0542143e1b`) and the 05-HIGH reference line keep their identifiers, because they are what a reader looks up.
- Neon, README consistency: both QSB-129 rows now say "versions of the Linux kernel packages", and the 08-MEDIUM row says "open and in review".

## Facts updated since round 7 (new sources, 15 December 2026)

- README, 00a section: "The updates of 15 December 2026, Xen 4.19.6-8 for QSB-130 and 4.19.6-9, don't contain it either."
- README, 00c paragraph: XSA-543 is dated 3 December 2026, as QSB-126 says ("On 2026-12-03, the Xen Project published XSA-543"); QSB-126 itself is dated 4 December. Added XSA-552 of 15 December 2026 for the vCPU time-area race of `00c` (patch `11327-02`), in the Qubes package `4.19.6-9`, and a pointer to `00f` for the other advisories.
- README, netback row: "Net qubes boot the VM kernels of those packages by default." XSA-547 paragraph: Linux 6.18.68, 7.3.9 and 6.12.122 contain it.
