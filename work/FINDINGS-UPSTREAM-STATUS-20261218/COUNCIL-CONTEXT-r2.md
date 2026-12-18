# Context for the prose review of docs.patch (tracker faycalbaklouti/qubes-os-security-lab)

The patch updates the tracker's public status page `advisories/UPSTREAM-STATUS.md` from its check of 17 Dec 23:05 UTC to a re-check that ended at 18 Dec 02:13 UTC. Readers: Qubes maintainers and users. The page must keep its structure, its state definitions and exact counts. Private mail is never quoted and its authors are never named. The page's rules: a label alone is not a maintainer reaction, and an unreviewed PR of ours doesn't move a row to "fix under review". The plan with the options is below the table.

## Facts and the evidence behind each changed row

| Change | Evidence |
|---|---|
| zfs row: our fix went out as QubesOS/qubes-zfs#5 "Skip qube volumes in zpool import [sec:mid]", opened 17 Dec 23:14:02 UTC, "Fixes QubesOS/qubes-issues#11424". No comment, review or label by anyone (GitHub data of 01:29 UTC and search at 02:04 UTC). | https://github.com/QubesOS/qubes-zfs/pull/5 |
| Its first CI pipeline 3215604896 failed: prep and build jobs passed, the install job failed at 23:23:34 UTC while pulling the host-fc41 image, log line `dial tcp: lookup cdn.registry.gitlab-static.net: no such host`; the allowed-to-fail repro job also failed. No later pipeline. The proof page says: "Outside CI, the same script then installed that pipeline's packages in the same image (build/ci-2026-12-17/install-ci-artifacts.log)". | https://gitlab.com/QubesOS/qubes-zfs/-/pipelines/3215604896, job https://gitlab.com/QubesOS/qubes-zfs/-/jobs/19099541445, tracker proofs/QubesOS__qubes-zfs__zpool-import-qube-volumes/README.md (commit 44ca6ae3) |
| #6829 row: ben-grande on #1044, 21:15:25 UTC: "I don't like how it was and neither how it is now. It also doesn't fix the original issue ... because `detach_network` failure can break the loop also." We pushed a revision at 23:13 UTC (new first commit "Continue default_netvm updates after an attach error") and commented at 23:20:13 UTC: "One qube's libvirt error no longer stops the `default_netvm` loop." ... "Should a failed detach also block that qube's traffic through the old net qube (qubesd doesn't do this today), or is the warning in its log enough?" No answer since. The PR stays a draft. | https://github.com/QubesOS/qubes-core-admin/pull/1044#issuecomment-7824336521 |
| New Medium row, not reported: Xen grant tables. Proof page title: "Xen 4.20 and earlier: an x86 PV guest can crash Xen with GNTTABOP_cache_flush"; "The flush runs into the next page of the Xen direct map"; "For Qubes OS this is denial of service only, which Qubes OS doesn't count as a security issue." Priority: Xen sec:mid (verifier EXP-U67-ver). The mail to security@xenproject.org is unsent; a new Claude writer lane is rewriting it (orchestrator's fact; findings table, Held). | tracker proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md (published 17 Dec, commit a4961130) |
| Not rated, not reported: the forum guides #3354 and #13749 join #35168. The findings table (18 Dec 02:00 UTC) added them as their own held rows: "The user decided on 17 Dec that every forum guide with a live-confirmed leak gets a drafted courtesy note, which the user posts. All three are drafted". Agents never post on the forum (workspace rule: the forum account is the owner's). No [kind:priority] judge ran on any guide, so they are not rated. | findings table rows "Forum guide #3354" and "#13749"; advisory 03/02 rows #3354 and #13749 (MEDIUM, LIVE-CONFIRMED, Trace 45) |
| #3354 facts: the guide says "you can prevent dns-leak" with the firewall option "Limit outgoing internet connections to…", which always adds DNS and ICMP rules. With a stand-in tunnel down, 3 of 4 test DNS queries and a ping left sys-net in cleartext; port 80 stayed blocked. First post last edited 2023-09-07, last post 2024-03-14 (forum JSON, 02:12 UTC). | advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md; traces/45-...txt section D |
| #13749 facts: the first post's iptables rules don't exist on 4.2 and 4.3, so all test queries bypassed the local resolver in cleartext; the advisory: "the guide's sole promise of DNS encryption silently does nothing on 4.2/4.3". Post #119's nftables rules protected DNS at first, but after the sys-dns net qube was set to none and back all test queries left in cleartext. First post last edited 2023-09-07, last post 2026-05-20. | same advisory; Trace 45 sections A to C; README.md row 6 |
| #35168: first post unchanged since 2025-07-31, last post 2026-11-21 (forum JSON). | https://forum.qubes-os.org/t/35168 |
| #11423 row: the advisory page `02-outside-threat-model-worth-fixing/92-LOW-OPTIN-limited-gui-domain-can-assign-dom0-pci-devices.md` was published at 00:04 UTC (commit 986d19c36). Its "scripts and logs" link is the proof the row linked before. | tracker |
| Wyng link: https://github.com/tasket/wyng-backup/issues/311 returns 404 (the repository exists on GitHub). Codeberg API: issue 311 "Unencrypted archive can be swapped in place of encrypted archive", closed 13 Dec, updated 15 Dec. Newest tag still v0.8.1 (31 May). | https://codeberg.org/tasket/wyng-backup/issues/311 |

Re-checked with no change since 23:05 UTC: GitHub search `involves:faycalbaklouti`, `org:QubesOS`, `repo:linuxboot/heads`, `repo:mirage/qubes-mirage-firewall` updated since 23:05 (only our #1044, qubes-zfs#5 and non-security items); every lore thread of ours (newest message 17 Dec 14:41 UTC); win-pv-devel December (ends at our msg00083); the SeaBIOS thread (0 replies); virglrenderer-devel (newest month September); xen-announce (newest XSA-552, 15 Dec); secpack (newest commit 17 Dec 13:59 UTC); Xen staging, Linux master and QEMU master feeds (nothing touching the reported code); xenvif and xenvbd master heads unchanged (c042e3b, df4cd2c). Private mail rests on the orchestrator's verified facts; the action log shows no mail of ours after 22:41 UTC.

## Counts after the patch

Fixed 12, merged not released 3, under review 18, maintainer reaction 14, no reaction 53, not reported 4, total 104. High 4, Medium 31, Low 37, Not rated 20, Fixed 12. Every heading equals its rows.


## Round 1 and what changed since

Round 1 (cutter and reader, GPT 6.3 Astra) was clean. The answers to every point are below, and the interdiff since round 1 follows them. The added Codeberg sentence answers the reader's question 5. Round 2 reviews the whole patch again, with the interdiff as the part that changed.

# Round 1 responses (FINDINGS-UPSTREAM-STATUS-20261218, prose, author Claude Opus 5.5)

Critics: cutter and reader, both openai/gpt-6.3-astra. RESULT: clean (0 open reader points). `git diff --shortstat` before and after this round: 1 file changed, 28 insertions(+), 14 deletions(-) both times; the accepted edits only reworded changed lines and added one sentence to a line the patch already changed.

The brief says this is a delta: "keep the page's structure and wording wherever nothing changed". So a cut on a line that the patch doesn't change is rejected for that reason alone. Changing it would be a rewrite outside this update, and the page's text already passed its earlier councils.

## Cuts

| # | Cut | Outcome | Reason |
|---|---|---|---|
| 1 | Intro, first sentence | rejected | unchanged line (delta rule) |
| 2 | "It was last checked on ... against GitHub, the mailing lists ..." to "Last checked on ..." | rejected | only the date and time changed; the list of sources tells readers what was checked |
| 3 | "The fixed findings follow at the end." | rejected | unchanged line |
| 4 | "Priority is the `[kind:priority]` tag of the report." | rejected | unchanged line |
| 5 | "Findings mailed as security reports on 10 to 12 December ..." | rejected | unchanged line |
| 6 | "The Qubes Forum guides are not rated either ..." to "Qubes Forum guides are unrated because ..." | rejected | "not rated" is the page's own term (the heading "Not rated"), and "either" ties the sentence to the one before |
| 7 | "We sent two pull requests that night. Neither has been reviewed yet." | rejected | unchanged line |
| 8 | "We turned [#1029] into those tests ..." | rejected | unchanged line |
| 9 | "That evening ben-grande said the draft still misses his original concern ..." | rejected | unchanged line; the cut also changes what he said ("overlooked") |
| 10 | "We revised the draft that night, so ..." to "In that night's revision, ..." | rejected | the new fact is that we revised the draft; the cut drops the actor and the act |
| 11 | "We also asked him whether ..." to "We asked whether ..." | rejected | "him" says whom we asked, the reviewer; "also" ties the question to the revision |
| 12 | "We sent the fix as a pull request on 17 December." to "We opened a fix PR ..." | rejected | the same sentence is in the split-gpg row of this page, and the page's prose says "pull request" |
| 13 | "... while the runner pulled a container image." to "... while pulling a container image." | accepted | applied as cut |
| 14 | "Outside CI, the packages from that run install without errors" to "That run's packages install cleanly outside CI" | rejected | "without errors" is what the log shows; "cleanly" is vaguer |
| 15 | "The report to the Xen security team is being rewritten and hasn't been sent yet." to "We're rewriting the report for the Xen security team." | accepted | applied as cut; the heading "not reported yet" already says it isn't sent, and the sentence now names who rewrites it |
| 16 | The forum paragraph's second sentence to "A courtesy note is ready for each thread. On 17 December the audit's owner decided to post them personally." | accepted with changes | now "A courtesy note for each guide below is drafted. On 17 December the audit's owner decided to post them on the forum." "Drafted" is the notes' state in the findings table; "personally" adds nothing that the first sentence ("The audit's agents never post on the Qubes Forum.") doesn't say |
| 17 | "The Qubes Forum WireGuard guide ..." to "The WireGuard guide ..." | rejected | unchanged line |
| 18 | OpenVPN row: drop "Qubes Forum", "that setting" to "it" | rejected | the rows keep the unchanged #35168 row's form; "it" could mean the guide or the setting |
| 19 | sys-dns row: drop "Qubes Forum" and "still" | rejected | the same form as above; "still" carries "despite the guide's promise" |
| 20 | "A later reply's nftables rules work at first, but not after the net qube of `sys-dns` ..." to "A reply's nftables rules work until the `sys-dns` net qube ..." | accepted with changes | now "A later reply's nftables rules work until the net qube of `sys-dns` is set to none and back." "The `sys-dns` net qube" could be read as sys-dns itself; "later" says it isn't the guide's first post |
| 21 | "The Qubes Forum guides were checked on their threads ..." to "We checked the Qubes Forum threads ..." | accepted in part | now "The Qubes Forum threads were checked for edits and new replies.", the shorter object in the passive voice the rest of the section uses |
| 22 | "The xenbits.xen.org web pages showed a bot check, ..." | rejected | unchanged line |

## Reader

| # | Point | Outcome |
|---|---|---|
| 1 to 4 | Summary, what changed, what readers would miss, why the guides are unrated | matches the plan; nothing to change |
| 5 | "How was the Wyng issue checked? Its link now points to Codeberg, but the methodology says every linked issue and PR was read through the GitHub API." | accepted: "How this was checked" now says "The Wyng issue is on Codeberg and was read through the Codeberg API." (closed 13 Dec, updated 15 Dec, by the API at 02:10 UTC). The other three checks the reader names were done: the count script (every heading equals its rows; 104 in both the table and the sections), the unsent state of the three new rows (EXP-U67-ver STATUS and the findings table's Held rows; the forum threads' public JSON at 02:12 UTC shows no post after 21 Nov 2026, 14 Mar 2024 and 20 May 2026), and the proof page's line "Outside CI, the same script then installed that pipeline's packages in the same image". |
| 6 | Sentences the reader would skim: four in the #6829 row and the xenbits sentence | rejected: all five are unchanged lines. The #6829 ones record what marmarek and ben-grande asked and what we did, which is what the page is for; the xenbits sentence says how two rows were checked |
| 7 | No "Testing and verification" fold | n/a: a tracker status page, not a pull request; "How this was checked" holds the method |


### Interdiff since round 1

```diff
--- round-1/advisories/UPSTREAM-STATUS.md
+++ round-2/advisories/UPSTREAM-STATUS.md
@@ -65,7 +65,7 @@
 - The 4.2 to 4.3 upgrade adds the disk of a qube to the LVM devices file of dom0.<br>[QubesOS/qubes-dist-upgrade#26]
 - qrexec passes the requested target, not the resolved one, to the RemoteVM transport.<br>[QubesOS/qubes-core-qrexec#263], [advisory][a2-20-medium]
 - A Windows qube can leak memory to its block-device provider when the sector size changes on a live disk.<br>No reply on win-pv-devel or on the Qubes issue yet, and no xenvbd commit since November. [win-pv-devel report][r2], [QubesOS/qubes-issues#11420], [advisory][a2-67-medium]
-- In dom0, `zpool import -a` imports and mounts a ZFS pool that a qube wrote to its own volume. The qube's code can then run in dom0.<br>We sent the fix as a pull request on 17 December. Its first CI run failed on a DNS error while the runner pulled a container image. Outside CI, the packages from that run install without errors ([proof][zfs-proof]). [QubesOS/qubes-issues#11424], [QubesOS/qubes-zfs#5], [advisory][a2-76-medium]
+- In dom0, `zpool import -a` imports and mounts a ZFS pool that a qube wrote to its own volume. The qube's code can then run in dom0.<br>We sent the fix as a pull request on 17 December. Its first CI run failed on a DNS error while pulling a container image. Outside CI, the packages from that run install without errors ([proof][zfs-proof]). [QubesOS/qubes-issues#11424], [QubesOS/qubes-zfs#5], [advisory][a2-76-medium]
 - Under opt-in onion-grater profiles, a workstation sees other workstations' onion services and lookups.<br>[Whonix/onion-grater#15], [Whonix/onion-grater#16], [advisory][a2-34-medium]
 - shaker serves every repository over `qubes.Git`, not only the one named in the call.<br>[unman/shaker#36], [advisory][a2-56-medium]
 - The OpenBSD template ships an unpatched DNS resolver, and its update check is off.<br>[Nio692001/qubes-bsd-guests#1], [advisory][a4-01-medium]
@@ -75,7 +75,7 @@
 
 ### Medium: not reported yet (1)
 
-- An x86 PV guest can crash Xen with a grant-table cache flush that runs past the end of its page. For Qubes OS this is a denial of service.<br>The report to the Xen security team is being rewritten and hasn't been sent yet. [proof][gnttab-proof]
+- An x86 PV guest can crash Xen with a grant-table cache flush that runs past the end of its page. For Qubes OS this is a denial of service.<br>We're rewriting the report for the Xen security team. [proof][gnttab-proof]
 
 ## Low (37)
 
@@ -158,11 +158,11 @@
 
 ### Not rated: not reported yet (3)
 
-The audit's agents never post on the Qubes Forum. For each of these guides, a courtesy note for its thread is drafted, and the audit's owner will post it, as they decided on 17 December.
+The audit's agents never post on the Qubes Forum. A courtesy note for each guide below is drafted. On 17 December the audit's owner decided to post them on the forum.
 
 - The Qubes Forum WireGuard guide with a namespace kill switch leaks client traffic outside the tunnel after the VPN qube's net qube is changed and changed back.<br>The guide is unchanged since July 2025. [forum.qubes-os.org/t/35168][r14], [advisory][a3-01-high]
 - The Qubes Forum OpenVPN guide says a Qubes firewall setting can prevent DNS leaks, but that setting always allows DNS and ping. With the tunnel down, DNS queries and a ping left sys-net in cleartext from the qubes behind the VPN qube.<br>The guide is unchanged since September 2023. [forum.qubes-os.org/t/3354][r26], [advisory][a3-02-high]
-- The Qubes Forum `sys-dns` guide promises encrypted DNS, but on Qubes OS 4.2 and later the qubes behind it still send DNS queries in cleartext. A later reply's nftables rules work at first, but not after the net qube of `sys-dns` is set to none and back.<br>The guide is unchanged since September 2023. [forum.qubes-os.org/t/13749][r27], [advisory][a3-02-high]
+- The Qubes Forum `sys-dns` guide promises encrypted DNS, but on Qubes OS 4.2 and later the qubes behind it still send DNS queries in cleartext. A later reply's nftables rules work until the net qube of `sys-dns` is set to none and back.<br>The guide is unchanged since September 2023. [forum.qubes-os.org/t/13749][r27], [advisory][a3-02-high]
 
 ## Fixed upstream (12)
 
@@ -401,6 +401,6 @@
 
 ## How this was checked
 
-Every issue and pull request linked above was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it. The default branches of the affected projects were checked for maintainer commits since 4 December, and the Qubes `updates-status` repository for whether a package is in a testing or a stable repository. Mailed reports were checked in the list archives (lore.kernel.org, lists.xenproject.org, lists.freedesktop.org, mail.coreboot.org) and in the audit's inbox. The Qubes Forum guides were checked on their threads for edits and new replies. Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories. The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git. Replies that came privately, for example from the Xen security team, are summarized only as "answered privately" and by the state that follows.
+Every issue and pull request linked above was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it. The Wyng issue is on Codeberg and was read through the Codeberg API. The default branches of the affected projects were checked for maintainer commits since 4 December, and the Qubes `updates-status` repository for whether a package is in a testing or a stable repository. Mailed reports were checked in the list archives (lore.kernel.org, lists.xenproject.org, lists.freedesktop.org, mail.coreboot.org) and in the audit's inbox. The Qubes Forum threads were checked for edits and new replies. Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories. The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git. Replies that came privately, for example from the Xen security team, are summarized only as "answered privately" and by the state that follows.
 
 Written with AI assistance: Claude Opus 5.5 ran the checks above and wrote this page, GPT 6.3 Astra reviewed this update, and no person checked it by hand.
```
