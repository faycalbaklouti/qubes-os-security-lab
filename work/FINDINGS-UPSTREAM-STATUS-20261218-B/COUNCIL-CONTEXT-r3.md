# Context for round 3 (the last) of the prose review of docs.patch (tracker faycalbaklouti/qubes-os-security-lab)

The patch updates the tracker's public status page `advisories/UPSTREAM-STATUS.md` from its check of 18 Dec 02:13 UTC to a re-check that ended at 18 Dec 05:57 UTC (`date -u`). Readers: Qubes maintainers and users. The page must keep its structure, its state definitions and exact counts. Private mail is never quoted and its authors are never named. The page's rules: "No reaction yet" means "Reported, and no maintainer has answered yet"; "Not reported yet" means "Written up here but not sent to the project"; a label alone is not a maintainer reaction, and an unreviewed PR of ours doesn't move a row to "fix under review". Only the lines this patch adds or removes are in scope; the unchanged lines passed earlier councils and stay as they are unless a fact changed. The plan with the options is below the table.

## Facts and the evidence behind each changed line

| Change | Evidence |
|---|---|
| Grant-table row moves from "Medium: not reported yet" to "Medium: no reaction yet". The report went to the Xen security team (security@xenproject.org) alone, no Cc, on 18 Dec 2026 at 05:28 UTC, as a short report without a patch, with the no-embargo note and the proof link. Subject: "x86: GNTTABOP_cache_flush can run past the end of a page and crash the host (4.17 to 4.20)". | The audit's send record (JUDGE-QUEUE/done/EXP-U67-gnttab-cache-flush-mail.md: "Sent 2026-12-18 05:28 UTC to security@xenproject.org, no Cc"; "no-embargo and public-tracker line present (body line 5), no placeholder or Signed-off-by") and the findings table row EXP-U67-01 |
| "No reply yet": no answer is recorded. The orchestrator's brief to this lane (05:41 UTC) reports none, and the lane can't read the private inbox (same limit as the 02:13 refresh). The 17 December private Xen reports are listed the same way. | brief; page rows "Private report to the Xen security team, 17 December" |
| Priority stays Medium: the report's tag is Xen sec:mid (Qubes OS bug:low, denial of service only). The description sentence is unchanged from the previous refresh. | findings table row EXP-U67-01; page line "For Qubes OS this is a denial of service." |
| The proof link stays the relative link to proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md. The mail links the same folder at tracker commit a4961130; the README is unchanged since then (`git diff a4961130 HEAD` is empty). Its title: "Xen 4.20 and earlier: an x86 PV guest can crash Xen with GNTTABOP_cache_flush". | tracker HEAD bc5aeab6b |
| #1042 row, new sentences: "On 18 December we revised the fix so that an error on one qube no longer stops a change of the default net qube for the other qubes. ben-grande raised that problem on #1044." The PR was force-pushed at 03:30:07 UTC (two commits, committed 03:30:04 UTC). Its commit message: "Log QubesDB and libvirt errors instead of interrupting the shutdown or the netvm change. The net qube may be shutting down at the same time, and a default_netvm change must still reach the other qubes." Its body: "A failed write in `property-set:netvm` therefore doesn't stop a default_netvm change for other qubes. ben-grande pointed out that problem for detaching the old net qube on [#1044](...#issuecomment-7821201640), and this PR doesn't depend on how #1044 handles it." Its testing fold: "When libvirt failed for another qube sharing the first qube's address, the previous version stopped the default_netvm change at the first qube, while this version logged a warning and finished it." No review and no human comment on #1042; its only comment is the codecov bot's (edited 03:50:04 UTC). | GitHub API, 05:50 UTC: pulls/1042, /commits, /reviews (empty), /issues/1042/comments, /timeline |
| heads#2280 row: unchanged. Our issue body (edited, updated_at 03:26:53 UTC, 0 comments) now says: "Heads maintainer tlaurion is working on a fix in draft PR #2295. The QEMU results cover the two RFC patches below, not #2295." #2295 is open, draft, not merged, no reviews, last updated 15 Dec 16:10 UTC, which is what the row says. | GitHub API, 05:50 UTC |
| Counts: Medium "no reaction yet" 14 to 15; the "Medium: not reported yet (1)" sub-section is removed; state table "No reaction yet" 53 to 54 and "Not reported yet" 4 to 3; Medium stays 31 and the total 104. A script checked every heading against its rows, every priority against its sub-sections and the state table against the sections. | the page |
| Check time 02:13 to 05:57 UTC. Re-checked since 02:00 UTC with no other change: GitHub searches `involves:faycalbaklouti`, `org:QubesOS`, `repo:linuxboot/heads`, `repo:mirage/qubes-mirage-firewall` (05:49 UTC; only #1042 and heads#2280 of the page's items changed; a last sweep since 05:45 at 05:57 found nothing); QubesOS commit search (0); updates-status and secpack (newest QSB commit 17 Dec 13:59 UTC); xen-announce (ends at XSA-552); 11 lore thread feeds (newest message 17 Dec 14:41 UTC); win-pv-devel December (ends at our msg00083); SeaBIOS thread (0 replies); virglrenderer-devel (newest month September); forum threads #35168, #3354, #13749 (no new posts or edits); Codeberg Wyng #311 (closed, newest tag v0.8.1); xenvif, xenvbd and Xen staging heads unchanged (Xen staging newest commit 17 Dec 21:59 UTC); Linux master (one LoongArch merge) and QEMU master (none). Not readable: virglrenderer's GitLab API (bot check) and the private inbox. | lane work/recheck/ files |

# PLAN: status page refresh of 18 Dec 2026, 05:57 UTC (FINDINGS-UPSTREAM-STATUS-20261218-B)

skills loaded: qubes-description-quality and clear-human-communication about 2026-12-18T05:43Z, qubes-submission-council 06:01Z

## Problem

`advisories/UPSTREAM-STATUS.md` was last checked at 18 Dec 02:13 UTC. Since then the Xen grant-table report (EXP-U67-01) was mailed to the Xen security team alone at 05:28 UTC, so its row "not reported yet" is wrong, and QubesOS/qubes-core-admin#1042 got a revision at 03:30 UTC. The page must keep its structure, its state definitions and exact counts.

## Options for the grant-table row

1. Move it to "Medium: no reaction yet" with the wording of the other private Xen reports ("No reply yet. Private report to the Xen security team, 18 December"), keep its description, link the same proof, and drop the empty "Medium: not reported yet" sub-section.
2. The same, and add the affected range (Xen 4.17 to 4.20) to the description.
3. Keep it under "not reported yet" until the Xen team answers.

Choice: 1. The page's rule for "No reaction yet" is "Reported, and no maintainer has answered yet", which is the state of the 17 December Xen reports listed the same way. Option 3 contradicts the page's own rule. Option 2 adds a fact no sibling row carries (no Xen row states versions); the linked proof page already gives "Xen 4.20 and earlier", so the range is one click away. Empty sub-sections don't exist on the page (High and Low have none), so the heading goes.

## Options for #1042

1. One sentence on the revision and one that names where ben-grande raised the problem, after the existing sentences; the row stays "Low: no reaction yet" (no review, no maintainer comment on #1042).
2. Leave the row as it is ("No review of the fix yet" stays true).

Choice: 1. The row describes the PR's state, and the revision changes what the PR does for a default net qube change. The wording follows the #6829 row, which describes the matching change in #1044 ("an error on one qube no longer stops the loop").

## heads#2280

Our issue body now points to tlaurion's draft #2295. The row already says his draft is set to close our issue, has no review and is not merged; #2295 is unchanged since 15 Dec 16:10 UTC. No change.

## Intro

Only the check time changes. The sentence "Priority is the `[kind:priority]` tag of the report, or its planned tag when the report isn't sent yet" stays: it is a rule of the page and still true, even though no rated report is unsent now.

## Left out

- No index edits: README.md and advisories/README.md link the page without counts.
- No change to "How this was checked": it describes the page's method; this refresh re-checked the same public sources since 02:00 UTC and, like the last one, could not read the audit's private inbox.

Maintainers' preference: the tracker rule for user-facing docs keeps facts, links and counts exact and file names stable, and marmarek asked for concise texts without narration; the previous refreshes changed only the rows the facts changed (their delta rule), so this patch does the same.


## Round 1 and the answers

Round 1 (GPT 6.3 Astra, cutter and reader) was clean. The answers to every point follow; the only edit since round 1 adds "our draft" to the #1042 row.

# Responses to round 1 (FINDINGS-UPSTREAM-STATUS-20261218-B)

Author: Claude Opus 5.5. `git diff --shortstat` before and after these answers: "1 file changed, 6 insertions(+), 9 deletions(-)" both times; the only edit adds the two words "our draft".

## Cuts (GPT 6.3 Astra)

1. REPLACE "On 18 December we revised the fix so that an error on one qube no longer stops a change of the default net qube for the other qubes." WITH "With our 18 December revision, an error on one qube no longer blocks the default net qube change for others." Rejected. On this row "block" is the firewall's word: the row is about rules that let traffic through, and the #6829 row asks whether a failed detach "should block that qube's traffic", so "blocks the ... change" invites a misreading. "the default net qube change" also stacks the nouns into one (S10). The sentence keeps the shape of the #6829 row's "We revised the draft that night, so an error on one qube no longer stops the loop.", which describes the matching change in #1044.
2. REPLACE "ben-grande raised that problem on [QubesOS/qubes-core-admin#1044]." WITH "ben-grande raised this on [QubesOS/qubes-core-admin#1044]." Rejected. "that problem" says he raised the failure, not that he asked for our revision, and the reader's question 5 shows that this distinction matters. The sentence gets "our draft" instead (reader point 5).

## Reader (GPT 6.3 Astra)

1 to 4. They match what the patch means to say. No change.
5. "I'd also check whether the comment on #1044 concerned #1042 directly, since the entry still says nobody has reviewed the fix." Accepted. The sentence now reads "ben-grande raised that problem on our draft [QubesOS/qubes-core-admin#1044].", so a reader sees that his comment was on another pull request of ours and that #1042 itself has no review. #1044 is an open draft of ours (GitHub API at 06:07 UTC: state open, draft true, last updated 17 Dec 23:27 UTC). The other checks in this answer are covered by the evidence: the send record gives 05:28 UTC and no reply is recorded (the orchestrator's brief of 05:41 UTC; the lane can't read the private inbox, which SUMMARY.md says), and a script checked the counts.
6. The four skimmed sentences are unchanged lines outside this patch. Each states a rule of the page (where the fixed findings are, how priority is set, which findings are not rated), and earlier councils passed them. Kept under the delta rule; PLAN.md gives the reason for keeping "or its planned tag when the report isn't sent yet".
7. No "Testing and verification" section: not part of a tracker status page. No change.

Next: round 2 on the whole patch, with the interdiff since round 1.


## Interdiff from round 1 to round 2

```diff
--- /srv/lanes/FINDINGS-UPSTREAM-STATUS-20261218-B/work/docs-r1.patch	2026-12-18 06:06:22.236039105 +0000
+++ /srv/lanes/FINDINGS-UPSTREAM-STATUS-20261218-B/docs.patch	2026-12-18 06:07:03.789183933 +0000
@@ -1,5 +1,5 @@
 diff --git a/advisories/UPSTREAM-STATUS.md b/advisories/UPSTREAM-STATUS.md
-index dcf742e83..6d0377768 100644
+index dcf742e83..bc70695fd 100644
 --- a/advisories/UPSTREAM-STATUS.md
 +++ b/advisories/UPSTREAM-STATUS.md
 @@ -1,6 +1,6 @@
@@ -49,7 +49,7 @@
  - openQA unpacks a pull request's repo artifact with symlinks that reach files outside it.<br>[QubesOS/openqa-tests-qubesos#70], [advisory][a2-75-low]
  - sys-gui keeps global write access after its permissions are lowered to `ro`.<br>[QubesOS/qubes-issues#11416], [QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102], [advisory][a2-84-low]
 -- A qube's firewall chain stays in the net qube it leaves, so the next qube with that address briefly gets its rules.<br>No review of the fix yet. After our comment, andrewdavidwong reopened the older report on 16 December. [QubesOS/qubes-core-admin#1042], [QubesOS/qubes-issues#6733], [advisory][a2-78-low]
-+- A qube's firewall chain stays in the net qube it leaves, so the next qube with that address briefly gets its rules.<br>No review of the fix yet. After our comment, andrewdavidwong reopened the older report on 16 December. On 18 December we revised the fix so that an error on one qube no longer stops a change of the default net qube for the other qubes. ben-grande raised that problem on [QubesOS/qubes-core-admin#1044]. [QubesOS/qubes-core-admin#1042], [QubesOS/qubes-issues#6733], [advisory][a2-78-low]
++- A qube's firewall chain stays in the net qube it leaves, so the next qube with that address briefly gets its rules.<br>No review of the fix yet. After our comment, andrewdavidwong reopened the older report on 16 December. On 18 December we revised the fix so that an error on one qube no longer stops a change of the default net qube for the other qubes. ben-grande raised that problem on our draft [QubesOS/qubes-core-admin#1044]. [QubesOS/qubes-core-admin#1042], [QubesOS/qubes-issues#6733], [advisory][a2-78-low]
  - A qube's MMIO requests can end up in a dom0 RAM page when a PV dom0 on the unreleased qubes-dev kernel serves a VirtIO device for it. No released Qubes OS kernel has this code.<br>[QubesOS/qubes-issues#11422]
  - An opt-in limited sys-gui can assign dom0's PCI devices to the qubes it displays.<br>[QubesOS/qubes-issues#11423], [advisory][a2-92-low]
  - quBSD: jailed apps can read the clipboard through xephyr-xclip without a paste.<br>[BawdyAnarchist/quBSD#13], [BawdyAnarchist/quBSD#14], [advisory][a2-62-high]
```


## Round 2 and the answers

Round 2 (GPT 6.3 Astra, cutter and reader) was clean. The answers to every point follow; the only edit since round 2 names #1042 in the revision sentence of its row.

# Responses to round 2 (FINDINGS-UPSTREAM-STATUS-20261218-B)

Author: Claude Opus 5.5. `git diff --shortstat` before and after these answers: "1 file changed, 6 insertions(+), 9 deletions(-)" both times; the only edit names #1042 in the revision sentence.

## Cut (GPT 6.3 Astra)

1. REPLACE "On 18 December we revised the fix so that an error on one qube no longer stops a change of the default net qube for the other qubes." WITH "With our 18 December revision, a change to the default net qube reaches the other qubes even if one encounters an error." Rejected. This form avoids the two problems of the round-1 cut, but the reader's question 5 shows that the sentence must say which pull request was revised. "we revised the fix in [QubesOS/qubes-core-admin#1042]" does that in the main clause, and the cut's fronted "With our 18 December revision" can't carry the link as plainly. The cut's "even if one encounters an error" also leaves "one" without its noun. The #6829 row describes the matching change in #1044 with the same "no longer stops".

## Reader (GPT 6.3 Astra)

1 to 4. They match what the patch means to say. No change.
5. "confirm whether the firewall revision landed on #1042 or #1044. The paragraph names both without saying which was revised." Accepted. The sentence now reads "On 18 December we revised the fix in [QubesOS/qubes-core-admin#1042] so that ...". This follows the page's convention: the #6829 row names its pull requests inline and repeats them in its link list. The force-push of 18 Dec 03:30:07 UTC is on #1042 (GitHub timeline, head_ref_force_pushed). "No review of the fix yet" still applies: #1042's reviews list is empty and its only comment is the codecov bot's (GitHub API, 05:50 UTC). The Xen report's send time and the missing reply rest on the send record and the orchestrator's brief, as in round 1.
6. The four skimmed sentences are unchanged lines outside this patch. Each states what the page covers or one of its rules, and earlier councils passed them. Kept under the delta rule.
7. No "Testing and verification" section: not part of a tracker status page. No change.

Next: round 3, the last round, on the whole patch with the interdiff since round 2. No edit may follow it.


## Interdiff from round 2 to round 3

```diff
--- /srv/lanes/FINDINGS-UPSTREAM-STATUS-20261218-B/work/docs-r2.patch	2026-12-18 06:10:10.868333804 +0000
+++ /srv/lanes/FINDINGS-UPSTREAM-STATUS-20261218-B/docs.patch	2026-12-18 06:10:43.195668501 +0000
@@ -1,5 +1,5 @@
 diff --git a/advisories/UPSTREAM-STATUS.md b/advisories/UPSTREAM-STATUS.md
-index dcf742e83..bc70695fd 100644
+index dcf742e83..ac870c8af 100644
 --- a/advisories/UPSTREAM-STATUS.md
 +++ b/advisories/UPSTREAM-STATUS.md
 @@ -1,6 +1,6 @@
@@ -49,7 +49,7 @@
  - openQA unpacks a pull request's repo artifact with symlinks that reach files outside it.<br>[QubesOS/openqa-tests-qubesos#70], [advisory][a2-75-low]
  - sys-gui keeps global write access after its permissions are lowered to `ro`.<br>[QubesOS/qubes-issues#11416], [QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102], [advisory][a2-84-low]
 -- A qube's firewall chain stays in the net qube it leaves, so the next qube with that address briefly gets its rules.<br>No review of the fix yet. After our comment, andrewdavidwong reopened the older report on 16 December. [QubesOS/qubes-core-admin#1042], [QubesOS/qubes-issues#6733], [advisory][a2-78-low]
-+- A qube's firewall chain stays in the net qube it leaves, so the next qube with that address briefly gets its rules.<br>No review of the fix yet. After our comment, andrewdavidwong reopened the older report on 16 December. On 18 December we revised the fix so that an error on one qube no longer stops a change of the default net qube for the other qubes. ben-grande raised that problem on our draft [QubesOS/qubes-core-admin#1044]. [QubesOS/qubes-core-admin#1042], [QubesOS/qubes-issues#6733], [advisory][a2-78-low]
++- A qube's firewall chain stays in the net qube it leaves, so the next qube with that address briefly gets its rules.<br>No review of the fix yet. After our comment, andrewdavidwong reopened the older report on 16 December. On 18 December we revised the fix in [QubesOS/qubes-core-admin#1042] so that an error on one qube no longer stops a change of the default net qube for the other qubes. ben-grande raised that problem on our draft [QubesOS/qubes-core-admin#1044]. [QubesOS/qubes-core-admin#1042], [QubesOS/qubes-issues#6733], [advisory][a2-78-low]
  - A qube's MMIO requests can end up in a dom0 RAM page when a PV dom0 on the unreleased qubes-dev kernel serves a VirtIO device for it. No released Qubes OS kernel has this code.<br>[QubesOS/qubes-issues#11422]
  - An opt-in limited sys-gui can assign dom0's PCI devices to the qubes it displays.<br>[QubesOS/qubes-issues#11423], [advisory][a2-92-low]
  - quBSD: jailed apps can read the clipboard through xephyr-xclip without a paste.<br>[BawdyAnarchist/quBSD#13], [BawdyAnarchist/quBSD#14], [advisory][a2-62-high]
```
