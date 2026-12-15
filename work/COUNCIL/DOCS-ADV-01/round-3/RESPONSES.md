# DOCS-ADV-01, round 3 (prose): answers to every point

Round 3 had three valid critiques: GPT 6.3 Astra (10 blocking points), Gemini 4 Neon (4 blocking points, three of them shared with GPT) and Claude Opus 5.5 (none blocking). All blocking points are fixed in the pages. The fixes were written by Claude Fable 5.1 (01-HIGH, 02-HIGH, 05-MEDIUM and 06-MEDIUM, session of 15 December 09:46 to 10:08 UTC) and by Claude Opus 5.5 (all other pages, the final pass and these answers). `delta-round3-to-round4.patch` shows every change since round 3 (20 files, 224 lines added, 192 removed).

Two memory-reflection copies of the author's session ran on Claude Sonnet 5.5 between 12:13 and 13:06 UTC and made five small edits (08-MEDIUM, folder-01 README, 05-HIGH, RETRACTED-00c, VPN 02). Sonnet is not one of the writers chosen for these pages, so Claude Opus 5.5 checked each fact again and rewrote each of those passages; none of their wording remains.

All quotes below are from the pages as they are now.

## GPT 6.3 Astra, blocking

1. 04-HIGH said a restored backup "fails open to `0 accept`" and that this was "verified by a unit test, not live". Fixed. The row now reads: "A backup has no `firewall.xml` for the named disposable | Shown by the unit test, and live in a backup and restore on bare metal ([log]). The restored qube listed `drop` and had no `firewall.xml`. A restart after the restore was not run." The restart result stays in its own row.
2. The 04-HIGH workaround deletes rule 0 without checking it. Fixed. Before the block: "The example is for a named disposable that should drop all traffic. It adds a `drop` rule and then deletes rule 0, whatever that rule is. If the qube has rules that you want to keep, use example B in section 4 of the workarounds page instead. It saves the rules without deleting any of yours." The block itself is unchanged.
3. "Standalone patches" and "verified live in Trace 28" on 05-MEDIUM and the folder-01 index. Fixed. 05-MEDIUM: "Fix | The upstream pull request, and patches in this repository that need two earlier patches first." and "Neither file applies on its own any more." The evidence row separates the revisions: "Shown live ... on 3 December 2026, with the earlier `release4.3` revision of the patch, which still applied on its own. The current revision of 9 December, reformatted for lint and dependent on `11318`, was unit-tested in a container and not run live." The index: "An earlier revision, which still applied on its own, was verified live in Trace 28. The current files need earlier patches first."
4. "25 seconds past expiration" on 05-MEDIUM. Fixed in the lead, the evidence table and the test section: "`qubesd` was restarted while a 20-second rule was active. After a 25-second wait the rule had expired and `qvm-firewall` listed only `0 drop`, but the qube still got 2 of 2 ping replies." Trace 11 is unchanged.
5. "Section 2 of the workarounds page" on VPN 01 and VPN 02. Fixed in all three places: "section 8, step 2 of WORKAROUNDS.md", linked to `#step-2-two-layers-that-fail-closed`. The reference to section 2 of the review document stays.
6. "Live captures in dom0" and "All live results are `tcpdump` captures on `sys-net`". Fixed. VPN README: "The report keeps live captures in `sys-net`, namespace models of R4.3 and source readings apart." VPN 02: "#35168, #19141, #13749 (posts #1, #17 and #119) and #3354 have live packet captures from Qubes OS 4.3.2. Trace 45 also checked live which `iptables` packages two templates install by default. Every other traffic result comes from the Linux network-namespace model or from source reading".
7. "The per-qube rules of Qubes do clear such connections" on VPN 01. Fixed: "Qubes normally clears such connections when the firewall rules of a qube change, but 07-MEDIUM shows cases where it doesn't."
8. Update instructions on 01-HIGH, 02-HIGH and 06-MEDIUM. Fixed. 01-HIGH: "To see which kernel packages are installed, run `rpm -q kernel kernel-latest kernel-612` in dom0. The kernel that dom0 runs is shown by `uname -r`, and it changes only after the restart." 02-HIGH: "Install `qubes-gui-daemon` 4.3.20 or later in dom0, and in any template used for an interface qube". 06-MEDIUM: "After the restart, `uname -r` inside each net qube shows the kernel it runs. A net qube that runs a kernel from its own distribution ... needs that distribution's update instead. QSB-129 says the same."
9. "Jinja2 ... is immune to template injection" on 04-HIGH, 05-MEDIUM and RETRACTED-03. Fixed and scoped to the tests: "In its tests, the Jinja2 environment of `qubesd` (`autoescape=True`) rendered a template expression as plain text, so the injection attempt (SSTI) had no effect. The `lxml` parsers that were tested loaded no external entity (`XXE`)."
10. RETRACTED-06 and RETRACTED-19 claimed that old links still lead to the pages. Fixed. RETRACTED-06: "Its file name still contains the old name, so a search for that name finds this page and its link to the corrected report." RETRACTED-19: "The file name keeps its old `HIGH` label, so a search for the old name still finds this page." The retracted index already says that the old paths no longer resolve.

## GPT 6.3 Astra, non-blocking

1. Review coverage and the kept structure. No change needed.
2. Opening order and navigation. Kept as the critic recommends.
3. Evidence placement. Kept as the critic recommends.
4. Dated upstream and package status. Kept, and re-dated 15 December 2026 from the snapshot of 13:08 UTC and the package index of 13:20 UTC.
5. 05-HIGH lead. Accepted: "If it reads slowly, audio can keep arriving."
6. 08-MEDIUM, the pull-request run. Accepted: "0/5 with the pull request's `qubes-guid` bind-mounted over the installed 4.3.20 binary ([Trace 52])". The old command comments stay inside the verbatim blocks, with the sentence that Trace 52 supersedes them.
7. 06-MEDIUM and VPN 03-MEDIUM. Kept as recommended. VPN 03 now says: "Unsolicited pings from an uplink to a VPN-like inner interface got 4 of 4 replies before the change and none after it. The proof counts replies, because the capture at the destination ...".
8. "Makes the kill switch load slightly late at boot". Accepted on VPN 01 and VPN 02: "lets forwarding start before the kill-switch rules take effect".
9. Lab qube names. Accepted. On 04-HIGH the sentence about `k2-dvm` and `k2-named` moved into the evidence fold, right above the trace that uses those names. On 06-MEDIUM the sentence naming `m401-test` and `m502-test` is gone.
10. "The analysis found no path to code execution on the tested paths". Accepted on 04-HIGH and 05-MEDIUM: "The tests showed no code execution." The detail stays in the fold. "Each row is one report." is gone from the folder-01 index.
11. Retraction history, environment and attribution. Kept as recommended. The style-check failures that sit inside verbatim blocks and file names are listed separately in the lane summary.

## Gemini 4 Neon, blocking

1. 06-MEDIUM implied that `6.18.66-2` fixes XSA-547. Fixed, and updated with a new fact. The page now says: "Only XSA-546 was applied on top of `v6.18.66`, so a net qube on `6.18.66-2` still has the hash cache panic. The fix for XSA-547 came with the normal Linux `stable` updates instead. Linux 6.18.68, released on 14 December 2026, contains both fixes. On 15 December 2026 the `stable-6.18` branch of qubes-linux-kernel moved to 6.18.68, and the package `6.18.68-1` was in current-testing." Sources: kernel.org `ChangeLog-6.18.68` (stable commits `b3ac1cb3df61`, upstream `d369d8cad458`, and `9d9c2bcfca43`, upstream `eefd1a52182c`), qubes-linux-kernel `stable-6.18` commit `5545bd8` "Update to kernel-6.18.68" with reverts of the two direct XSA patches, and the package index of 13:20 UTC.
2. RETRACTED-00f undercounted the superseded patches. Fixed: "Five of the nine are superseded by official Xen fixes. Keep each one until the Qubes Xen package is rebased onto a version with that fix, then drop it." A table lists `11327-01` (XSA-543), `11327-03` (XSA-550), `11327-04` (XSA-548), `11327-05` (XSA-551) and `11327-06` (XSA-542), from `verification/xen-recheck-2026-12-12/README.md`.
3. "Live captures in dom0" on the VPN README. Fixed, see GPT point 6.
4. Link claims on RETRACTED-06 and RETRACTED-19. Fixed, see GPT point 10.

## Gemini 4 Neon, non-blocking

1. Pages read and intended changes checked. No change needed.
2. Short and ISO dates. Accepted: "7 September 2023" on VPN 02, and no short dates remain on the folder-01 index.
3. The 00a detail section on the folder-01 index. Accepted: "The dom0 code execution was shown only with a test helper in dom0."
4. Why a dom0 kernel update fixes a net-qube driver. Accepted in the index row: "Fixed by QSB-129 in three dom0 kernel packages, such as `6.18.66-2`, which net qubes boot by default." 06-MEDIUM explains it in "What to do".
5. W11 identifier density. Partly accepted. Mechanism sentences moved their file and line lists into the folds where they repeated them. Ten W11 warnings remain: lists of qube names, versions, commits or harness files (06-MEDIUM line 75, 07-MEDIUM line 32, 08-MEDIUM lines 422 and 475, folder-01 index lines 77, 79, 87, 168, 170 and 172). Writing those as words would hide the exact identifiers a reader needs to check them.
6. S11 parentheticals on 06-MEDIUM and 08-MEDIUM. Accepted. The sentences were split, and style-check reports no S11 warning on any page.
7. W12 "of the" constructions. Accepted. The listed phrases are possessives now, or shorter noun phrases where a table would otherwise exceed a 390 px screen.
8. Legacy terms in plain prose. Accepted. What remains is the property name `audiovm` in code font on 05-HIGH and a file name in a link target on the retracted index.
9. Lab qube names on 06-MEDIUM. Accepted, see GPT non-blocking point 9.
10. Cross-page details: (a) the VPN README notice is a plain paragraph now, as on the folder-01 index; (b) the 00a status row says "Upstream status, checked 15 December 2026"; (c) 02-HIGH names the templates of interface qubes; (d) 04-HIGH names the bare-metal restore log, see GPT point 1.

Choice: the critic kept verbatim blocks, existing file paths and both microphone series. The pages do the same.

## Claude Opus 5.5, non-blocking

1. Pages read. No change needed.
2. 07-MEDIUM, the pull request "cuts both flows". Accepted: the row adds "Its changes for IPv6 link-local addresses and for the Qubes virtual DNS addresses were unit-tested only."
3. 07-MEDIUM, the withdrawn patch 05. Accepted: "The file under that name is now a placeholder without a diff, and the original is kept as `05-UNSAFE-qubes-core-agent-linux-firewall-and-nftables.patch`."
4. RETRACTED-00c, a package state dated 4 December. Accepted, now dated 15 December: "On 15 December 2026 Xen `4.19.6-7` was still only in security-testing and current-testing. The `current` repository still had `4.19.6-5`."
5. RETRACTED-00c title. Accepted: "Retracted QSB rating: Xen grant-table and vCPU time-area bugs (qubes-issues#11327)".
6. Retracted index, the dropped "unchanged". Accepted: "They are kept here so the history stays public, and their wording before the rewrite of 15 December 2026 is at commit `32f9e19e`", linked to that commit.
7. 07-MEDIUM, "Am I affected?" against "Who is affected". Kept, with a reason: "Am I affected?" is a check command under "What to do", and the later section answers both questions in its title, "Who is affected, and why it is in the threat model", as on 02-HIGH. The two don't compete once the reader sees the first is a check.
8. 07-MEDIUM run-in fragments. Accepted: the three fragments became two `###` headings under "How the bugs work", "Port ranges are compared as strings" and "Protocols without ports and DNS flows are skipped".
9. 07-MEDIUM "In plain English:". Accepted: the frame is gone.
10. VPN 02, "keeps three kinds of evidence strictly apart". Accepted: "Three kinds of evidence are kept apart: live captures, a model in Linux network namespaces, and source reading."
11. VPN 02, internal round names. Accepted: "Third review pass, with live Trace 45, on 9 December 2026." "Integrated in Round 2" is gone.
12. VPN 02, over-split sentences. Accepted, merged as suggested.
13. VPN 02, "make no claims that touch Linux forwarding". Accepted: "These guides don't set up Linux forwarding or DNS redirection, so this audit found no leak surface of that kind in them."
14. Dates. Accepted, see Gemini non-blocking point 2.
15. VPN 02, #25107 under "Guides without a leak rating". Accepted: the section is now "Guides rated informational, unrated or retracted".
16. Redundant notation in parentheses. Accepted: "(`>15`)", "(`>=2`)" and "(`1 -> 0`)" are gone.
17. 07-MEDIUM lead. Accepted: "A compromised qube keeps connections that it opened before you tightened its firewall."

Choice: keep the rewrite of the retracted pages and link the text as retracted. Done, see point 6.

## New facts since round 3 (15 December 2026)

- qubes-gui-daemon#193: marmarek reviewed it at 11:53 UTC with an inline comment, asking whether it would be enough to refuse flipping override-redirect while a map request is pending or a local frame exists. 08-MEDIUM says the pull request is "open and in review" and gives his question in "The fix"; the folder-01 index says "in review".
- qubes-gui-daemon#198: DemiMarie commented on 14 December 2026, "pacat-simple-vchan certainly should not block." 05-HIGH quotes it in the status row.
- Package index of 13:20 UTC: current-testing also has kernel `6.18.68-1`, built from Linux 6.18.68, which contains the XSA-544, XSA-546 and XSA-547 fixes (kernel.org `ChangeLog-6.18.68`). 01-HIGH, 06-MEDIUM and the folder-01 index say so. The other package states are unchanged: `current` has `6.18.64-1`, `4.3.18-1` and `4.19.6-5`; security-testing has `6.18.66-2`, `4.3.20-1` and `4.19.6-7`.

## Checks after these changes

All 22 pages pass `tools/build.py` (verbatim blocks byte-identical), `render_md.py --check` (0 errors, 0 warnings) and the 390 px table check (0 tables too wide). `style-check --kind issue` reports failures only inside verbatim blocks (audit IDs in the trace lines of 00a and the command comments of 06-MEDIUM) and in link targets that are file names (review files on 08-MEDIUM, VPN 01 and VPN 02), plus the ten W11 warnings listed above.
