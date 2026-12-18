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


## Rounds 1 and 2, and what changed since round 2

Rounds 1 and 2 (cutter and reader, GPT 6.3 Astra) were clean. The answers to every point are below. Round 3 is the last round and reviews the whole patch again; the interdiff since round 2 is the part that changed.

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


# Round 2 responses (FINDINGS-UPSTREAM-STATUS-20261218, prose, author Claude Opus 5.5)

Critics: cutter and reader, both openai/gpt-6.3-astra. RESULT: clean (0 open reader points). `git diff --shortstat` before and after this round: 1 file changed, 28 insertions(+), 14 deletions(-) both times. The accepted edits reword lines the patch already changes, plus one clause in the intro's priority sentence, which the reader's question 5 is about.

## Cuts

| # | Cut | Outcome | Reason |
|---|---|---|---|
| 1 | "The Qubes Forum guides are not rated either, because they get courtesy notes ..." to "...either: they get courtesy notes ..." | rejected | the same meaning; "because" states the reason in plain words |
| 2 | "We revised the draft that night, so an error on one qube no longer stops the loop." to "...that night so one qube's error no longer stops the loop." | rejected | the same meaning; without the comma, "so" reads as a purpose, and the sentence reports a result |
| 3 | "Outside CI, the packages from that run install without errors" to "Outside CI, that run's packages install without errors" | rejected | the same meaning and length; answered the same way in round 1 (cut 14) |
| 4 | "A courtesy note for each guide below is drafted. On 17 December the audit's owner decided to post them on the forum." to "Each guide below has a draft courtesy note. On 17 December the audit's owner decided to post the notes there." | accepted | applied as cut. It fixes a real fault: "them" pointed back at the singular "a courtesy note" |
| 5 | "Every issue and pull request linked above was read through the GitHub API: ... The Wyng issue is on Codeberg and was read through the Codeberg API." to "Every linked GitHub issue and pull request was read through the GitHub API: ... The Wyng issue was read through Codeberg's API." | accepted | applied as cut. The first sentence said every linked issue went through the GitHub API, which the second sentence contradicted |

## Reader

| # | Point | Outcome |
|---|---|---|
| 1 to 4 | Summary, what changed, why the guides are grouped and not rated | matches the plan; nothing to change |
| 5a | "check that the 92 outstanding findings and 12 fixed findings account for all 104 entries" | checked by script after every round: 3 + 18 + 14 + 53 + 4 = 92 rows outside "Fixed upstream", 12 inside, and every heading equals its rows |
| 5b | "where the medium rating for the unsent Xen report comes from, since the page defines priority by the report's tag" | accepted: the priority sentence now reads "Priority is the `[kind:priority]` tag of the report, or its planned tag when the report isn't sent yet." The planned tag is Xen sec:mid from the verifier's verdict (EXP-U67-ver; the findings table's Held row). The earlier versions of the page sorted unsent items the same way (the zfs report under Medium, the fwupd fix under Low) without saying so |
| 5c | "For ZFS, I'd check that the linked proof distinguishes successful package installation from verification of the fix itself." | no change: the row claims only that the CI run's packages install outside CI. The proof page keeps that ("Builds", `build/ci-2026-12-17/install-ci-artifacts.log`) apart from its check of the fix ("Check the fix", and the runs before and after the fix) |
| 6 | Skimmed sentences: three in the #6829 row, the xenbits sentence, and "The guide is unchanged since September 2023." twice | rejected: the first four are unchanged lines (delta rule; answered in round 1). The two guide lines are new and stay, because they are the forum's form of "no reaction yet": the authors haven't changed the guides. The #35168 row has the same sentence |
| 7 | No "Testing and verification" fold | n/a: a tracker status page, not a pull request |


### Interdiff since round 2

```diff
--- round-2/advisories/UPSTREAM-STATUS.md
+++ round-3/advisories/UPSTREAM-STATUS.md
@@ -12,7 +12,7 @@
 | Not reported yet | 4 | Written up here but not sent to the project; the row says why. |
 | Total | 104 | |
 
-Priority is the `[kind:priority]` tag of the report. Findings mailed as security reports on 10 to 12 December, before the tags existed, and the reports of 16 December that the Xen security team classifies itself are listed as not rated. The Qubes Forum guides are not rated either, because they get courtesy notes instead of tagged reports. The report on Xen FRED and `spec-ctrl=ibpb-entry` isn't counted. The Xen security team answered on 17 December that it is intended behaviour, not a security issue ([retracted reports][retracted]).
+Priority is the `[kind:priority]` tag of the report, or its planned tag when the report isn't sent yet. Findings mailed as security reports on 10 to 12 December, before the tags existed, and the reports of 16 December that the Xen security team classifies itself are listed as not rated. The Qubes Forum guides are not rated either, because they get courtesy notes instead of tagged reports. The report on Xen FRED and `spec-ctrl=ibpb-entry` isn't counted. The Xen security team answered on 17 December that it is intended behaviour, not a security issue ([retracted reports][retracted]).
 
 ## High (4)
 
@@ -158,7 +158,7 @@
 
 ### Not rated: not reported yet (3)
 
-The audit's agents never post on the Qubes Forum. A courtesy note for each guide below is drafted. On 17 December the audit's owner decided to post them on the forum.
+The audit's agents never post on the Qubes Forum. Each guide below has a draft courtesy note. On 17 December the audit's owner decided to post the notes there.
 
 - The Qubes Forum WireGuard guide with a namespace kill switch leaks client traffic outside the tunnel after the VPN qube's net qube is changed and changed back.<br>The guide is unchanged since July 2025. [forum.qubes-os.org/t/35168][r14], [advisory][a3-01-high]
 - The Qubes Forum OpenVPN guide says a Qubes firewall setting can prevent DNS leaks, but that setting always allows DNS and ping. With the tunnel down, DNS queries and a ping left sys-net in cleartext from the qubes behind the VPN qube.<br>The guide is unchanged since September 2023. [forum.qubes-os.org/t/3354][r26], [advisory][a3-02-high]
@@ -401,6 +401,6 @@
 
 ## How this was checked
 
-Every issue and pull request linked above was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it. The Wyng issue is on Codeberg and was read through the Codeberg API. The default branches of the affected projects were checked for maintainer commits since 4 December, and the Qubes `updates-status` repository for whether a package is in a testing or a stable repository. Mailed reports were checked in the list archives (lore.kernel.org, lists.xenproject.org, lists.freedesktop.org, mail.coreboot.org) and in the audit's inbox. The Qubes Forum threads were checked for edits and new replies. Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories. The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git. Replies that came privately, for example from the Xen security team, are summarized only as "answered privately" and by the state that follows.
+Every linked GitHub issue and pull request was read through the GitHub API: its state, labels, comments, reviews and timeline, including commits that reference it. The Wyng issue was read through Codeberg's API. The default branches of the affected projects were checked for maintainer commits since 4 December, and the Qubes `updates-status` repository for whether a package is in a testing or a stable repository. Mailed reports were checked in the list archives (lore.kernel.org, lists.xenproject.org, lists.freedesktop.org, mail.coreboot.org) and in the audit's inbox. The Qubes Forum threads were checked for edits and new replies. Xen staging, Linux mainline and QEMU were searched for commits that touch the reported code, and the Xen advisory list for new advisories. The xenbits.xen.org web pages showed a bot check, so the Windows PV driver repositories were read over git. Replies that came privately, for example from the Xen security team, are summarized only as "answered privately" and by the state that follows.
 
 Written with AI assistance: Claude Opus 5.5 ran the checks above and wrote this page, GPT 6.3 Astra reviewed this update, and no person checked it by hand.
```
