# DOCS-ADV-01, part C, round 6 (prose): answers to every point

Part C covers 07-MEDIUM, 08-MEDIUM and the README of `advisories/01-in-qubes-threat-model-qsb/`. Round 6 had one valid critique, from GPT 6.3 Astra (4 blocking points). Gemini 4 Neon and Gemini 4 Carbon timed out at 900 s. Every point was checked against its source before the change. The fixes were written by Claude Opus 5.5 on 15 December 2026, between 15:45 and 16:40 UTC.

## GPT 6.3 Astra, blocking

1. 07-MEDIUM, "The same patch fixes a sibling finding". Fixed. The patch index lists `h12-04-qubes-core-agent-linux-ipv6-l4proto-{main,r43}.patch` for that finding, separate from `11321`. The old page had the same error ("fixed in the same patch"). New text: "A separate patch in the patch index, `h12-04-qubes-core-agent-linux-ipv6-l4proto`, fixes a related finding that needs opt-in IPv6."
2. 07-MEDIUM, IPIP under "unit tests". Fixed. `reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py` covers ICMP, ICMPv6, GRE, 6in4 and the DNAT DNS case, and has no IPIP example. The rows are now "GRE and 6in4 flows, and DNS flows behind `dnat-dns` | Source analysis and unit tests. Not shown live." and "IPIP flows | Source analysis only. Not shown live."
3. 07-MEDIUM, "Every range with mixed digit counts gets the lexicographical order wrong." Fixed: "String comparisons can give the wrong result when the numbers have different numbers of digits." The old page overstated this too ("every mixed-digit range ... inverted").
4. 08-MEDIUM, the inherited default and the checks. Fixed in four places. The preserved block says that a qube without its own setting uses "gui-default-override-redirect" of its GUI qube. Trace 52 run (c) shows the default on dom0 alone: `per-VM gui-override-redirect='' dom0 gui-default-override-redirect='disabled'`, `override_redirect = "disabled"` in `guid-conf.69`, and `framed_ovr_bad_states=0/5`.
   - After the block: "A qube without a setting of its own uses the `gui-default-override-redirect` of its GUI qube, which is dom0 by default."
   - Self-check: "A qube is protected if its own line says `disabled`, or if it says "not set" and the global default, printed first, is `disabled`. The check reads the default of dom0, which applies to every qube whose GUI qube is dom0."
   - Checking the workaround: "The first command checks the per-qube setting. If you set only the default on dom0, it shows no setting, which is expected, and the second command must show `disabled`". The block is unchanged. The paragraph after it adds "Trace 52 shows it for the default on dom0 alone, in run (c), with `/var/run/qubes/guid-conf.69`."
   - At a glance: "A qube is protected if its own `gui-override-redirect` is `disabled`, or if it has no setting and the `gui-default-override-redirect` of its GUI qube is `disabled`. Neither is set by default."

## GPT 6.3 Astra, non-blocking

1. 07-MEDIUM title and the index row. Accepted: "Tightening the firewall of a running qube can leave existing connections open", with the same words in the index row.
2. 07-MEDIUM line 46. Accepted: "Connections can then stay open after you revoke access in dom0, or after a temporary rule expires."
3. The two mechanism headings. Accepted in part: "Why it happens" is now "Implementation details". "How the bugs work" stays, because it holds the examples and the comparison table. No page links to either heading.
4. 08-MEDIUM, the Trace 52 note. Accepted. It now comes before the block: "A full restart of the qube and the global default were both tested live on 10 December 2026, in Trace 52. The comments in the block below are older than that test."
5. 08-MEDIUM, "completed the picture". Accepted: "Trace 52 tested the installed 4.3.20 package on 10 December 2026. `qubes-gui-daemon-4.3.20-1.fc41` was installed in dom0, and `qvm-start-daemon` started it normally."
6. 08-MEDIUM, the lab qube name and the reviewer sentence. Accepted in part. The table says "An app qube on `fedora-44-xfce` ... The traces and screenshots call it `t42-gui-vm`." The name stays once, because the traces and the 20 screenshots use it. The reviewer sentence is rephrased instead of deleted, because the section goes on to say "the first reviewer" and "the second reviewer": "Two reviewers from different model families looked at this issue, a first and a second reviewer. The model line at the end names them."
7. Folder-01 README heading. Accepted: "Official Qubes bulletins related to this audit". The table includes QSB-127, whose report is in folder 02. No page links to the old heading.
8. Folder-01 README, Trace 27. Accepted: "Trace 27, after the fix, recorded 10,000 rounds on each of two queues."
9. Folder-01 README, the Trace 46 sentence. Accepted: "The run covered eight of the active reports above and six reports now in `../retracted/`. The microphone report `05-HIGH` was added the following day." At commit `5953d590`, the last change to Trace 46 (10 December 2026), the folder held 14 advisory pages. Eight of them are active today under new names and six are retracted.
10. Page structure and evidence placement. Kept.
11. Status, attribution and references. Kept. The seven WORKAROUNDS anchors are listed in the lane summary for a check after the separate WORKAROUNDS rewrite lands.

CHOICE: the critic's choice is the plan's option. Nothing else changes.

Written by Claude Opus 5.5.
