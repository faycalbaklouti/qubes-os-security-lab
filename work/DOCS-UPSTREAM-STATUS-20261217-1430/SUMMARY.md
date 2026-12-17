# DOCS-UPSTREAM-STATUS-20261217-1430: summary

The tracker's status pages now show the upstream state of 17 December 2026, 15:40 UTC: the status page, the README, 15 advisories and 10 audit pages (27 files, 117 insertions, 80 deletions). `docs.patch` is the clean round-3 artifact of the prose council, byte for byte. It also carries the unpublished DOCS-README-STATUS-20261217 patch unchanged. The EXP-U36 live-run proof folder is staged for publication with the index row from its SUMMARY.md. Nothing was pushed, posted or mailed.

## Publish in this order

1. The proof folder, with the index row the EXP-U36 lane suggested (judge, publish_and_push.py):

   ```
   python3 /tmp/opencode/completion-20261212/publish_and_push.py \
     --src /srv/qubes-lab/runs/completion-20261212/DOCS-UPSTREAM-STATUS-20261217-1430/proof-for-publish/QubesOS__EXP-U36-live-verdict \
     --name QubesOS__EXP-U36-live-verdict \
     --row "| EXP-U36 items 01-06 | live run on Qubes OS 4.3.2 bare metal, verdicts by GPT 6.3 Astra | 03 absent; 04 present (running and halted qube); 01, 02, 06 not applicable on 4.3.2; 05 no verdict | [README.md](QubesOS__EXP-U36-live-verdict/README.md) |" \
     --msg "proofs: add the live run of six R4.4 behaviour checks on Qubes OS 4.3.2"
   ```

   Decide one point first. 13 raw-log file names contain the lab host name `perf3bm`, for example `proof-raw/01/P-A-perf3bm.log`. publish_proof.py scrubs that name inside files, turning it into "bare-metal host 2", but not in file names. So the names stay as they are, and in-text references in VERDICT-GPT.md, gpt-input.md and the NOTES files will no longer match them. The README links only directories, so its links work either way. There is one precedent for a host name in a published file name (`proofs/unman__shaker__gh-signing-key/logs/gh-perf2bm-run.sh`). I didn't rename anything, because the folder is the EXP-U36 lane's reviewed artifact. The staged copy has the same sha256 list as the original (73 files), no file matches the tracker's .gitignore, and it has no IPs, instance IDs or key markers.
2. `python3 docs_publish.py DOCS-UPSTREAM-STATUS-20261217-1430`. docs.patch links the folder from docs/audits/exp-u36-2026-12-14.md, so docs_publish.py skips a folder that step 1 already published. If step 1 was skipped, it publishes the folder itself, with its generic row (lane name, "see README").
3. `ops/tools/refresh_submissions_job.py`. docs/submissions.md is generated ("edit the script, not this page"), and its 4-hourly job last ran at 09:04 UTC. A hand edit would be overwritten, and a refresh landing before publication would make docs.patch fail to apply, so the page is not in the patch. An anonymous dry run of the generator at 15:33 UTC showed what the refresh changes: #1438 added as open, #193 merged, #11351 closed, the new labels on #11420, and new activity times (311 items).
4. Don't publish DOCS-README-STATUS-20261217 after this lane: its patch is inside docs.patch and would be an empty commit. Applying it before this one is fine. All three orders give tree e6a8c67548200ab1685de8e97636ccd83a58f46d on clean checkouts of 4da284f50: this patch alone, theirs then this, and this then theirs.

docs_publish.py writes its own commit message ("docs: rewrite upstream-status-20261217-1430 for clarity", plus a models line). `commit-msg.txt` has a message that fits the change better (style-check 0 failures, 0 warnings), if the message is passed by hand.

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against tracker `main` 4da284f50bd2 (sha256 2bc0eb1908a11421...) |
| `BASE.txt`, `FILES.txt` | Base commit and the 27 changed files |
| `PLAN.md` | Options, choice and the round-1 decision |
| `NOTES.md` | The source and check time of every new fact, and the checks |
| `commit-msg.txt` | Commit message for a manual publish |
| `proof-for-publish/QubesOS__EXP-U36-live-verdict/` | The staged proof folder (73 files, 1.8 MB) |
| `renders/` | Element screenshots at 1280 and 390 px, light and dark (`shots/`), contact sheets, and full-page shots of the README, the status page and the EXP-U36 audit page |

## What changed

| Page | Change |
|---|---|
| advisories/UPSTREAM-STATUS.md | 14 rows moved, every heading recounted (fixed 12, merged not released 3, under review 18, maintainer reaction 14, no reaction 48, not reported 3; total 98). The rule for unrated reports is restated. S43, S44, #11420 and the Gentoo row are updated. The opening and "How this was checked" record the 15:40 update, and two definitions are tightened: "no fix is under review" and "no maintainer has answered yet". |
| README.md | The opening count of fixes and rank 9 (fixed in 4.3.21, P: critical, issue closed, PR merged), and the "Issue and PR status checked" date. The section 1b intro now says two of five are open. A new "17 December 2026" entry covers the S09 fix, the 13 reports, the grant-table race (no security impact demonstrated) and the EXP-U36 run on 4.3.2. Also the other lane's rows 69, 148 and 166, byte for byte. |
| Advisories 08, 91, 85, 86, 87, 79, 67, 69 | Upstream lines: S09 merged and in 4.3.21 (and P: critical); #6768 comment and marmarek's answer; Xen reports sent on 17 December; xenvbd issue labelled; igb RFC sent |
| Folder 04 advisories 02, 03, 04, 05, 06, 07, 10 | Reports with their links: qubes-mcp #2, #3, #4; SeaBIOS list; qubes-salt-config#98, rated low with the priority judge's reason, file name kept; qubes-air#123; SecureDrop security contact |
| docs/audits exp-u33, u36, u37, u39, u41, u43, u50, u52, u56, u64 | "Where it went" cells and status sentences. exp-u33 still said "not reported upstream yet", although the report went out on 16 December. exp-u36 gains a dated section on the 17 December 4.3.2 run, keeping its 14 December limitation |

## Facts beyond the brief, found by checking the threads before writing

- S09 is fixed by the page's own definition ("a tagged release ... users can install"): tag `v4.3.21` on `release4.3` (13:59:42 UTC) holds the three fix commits, cherry-picked with "Fixes QubesOS/qubes-issues#11351". R4.3 `current-testing` lists qubes-gui-daemon-4.3.21-1.fc41, and `current` lists only 4.3.20. The brief's "not released yet" predates the tag. marmarek approved #193 at 13:53:09 and merged it at 13:55:01 UTC, and andrewdavidwong set P: critical at 13:46:36 UTC.
- The xen-devel grant-table report went out at 14:35:28 UTC (not 14:4x) and is archived as msg01346. PR QubesOS/qubes-linux-kernel#1438 opened at 14:37:50 UTC.
- The igb RFC series went out at 14:41:33 UTC, with the test scripts privately to the maintainers, Cc security@kernel.org.
- On #1029 we answered ben-grande's points at 04:34 and 04:40 UTC. His request for regression tests came at 09:07:53 UTC, in answer to our question.
- builderv2#277 opened at 02:13 UTC and builder-gentoo#15 switched to sqv at 02:22 UTC; the status row still said the builder change was needed.
- Rating of the new reports, by the subjects actually sent: three Xen MSI-X mails carried `[sec:mid]`/`[sec:low]`, the SeaBIOS mail `[sec:low]`. The FRED and SecureDrop reports carried no tag, so they are "not rated", like the untagged 16 December Xen reports. The igb series carried no tag either; it is a public RFC, not a report to a security team, so it keeps its advisory's LOW.
- The search found no other change since 02:36 on any thread involving the account that touches a page row. After 14:45 only #1438, core-admin-client#541 and desktop-linux-manager#363 changed. #541 and #363 show no maintainer comment, review or label event since 14:00.

## Owed to maintainers (not done here: this lane writes docs only)

- QubesOS/qubes-linux-kernel#1438: marmarek, 15:29:44 UTC: "Can you create a test for this? Is it reproducible easily enough to have reliable test? If so, https://github.com/QubesOS/qubes-core-admin/blob/main/qubes/tests/integ/network.py sounds like a good place for such a test." Priority: maintainer.
- QubesOS/qubes-core-admin#1029: ben-grande, 09:07:53 UTC: regression tests of the netvm switch on a normal and a Windows HVM are worth having even once vmm-xen#231 and stubdom-linux#78 merge. At 09:03:44 UTC he also wanted `detach_network()` moved to `property-set:netvm`, possibly in a separate PR.
- QubesOS/qubes-app-linux-usb-proxy#65: ben-grande reviewed at 09:30 UTC: squash the first two commits, and invalidate the cache on any exception (`QubesVMNotRunningError` when the domain is paused).
- ben-grande/qubes-core-admin#1: ben-grande, 10:08 UTC, asks to open the PR against the QubesOS repository and to answer there, quoting his comments.
- QubesOS/qubes-issues#6768: marmarek prefers restarting the prompt's one-second wait when a qube window covers it. The brief says that fix is being written.

## Follow-ups (not in this patch)

1. README line 70, the copy-out row, still lists only our closed builderv2#274. It sits next to the other lane's line 69, and a change there would make the two patches conflict. Suggested text (from DOCS-README-STATUS-20261217): "[qubes-builderv2#274][pr-qubes-builderv2-274], closed in favor of fepitre's [#276][pr-qubes-builderv2-276] (merged on 16 Dec 2026)".
2. advisories/README.md counts folder 04 as 4 reports "as of 16 December"; the folder has 10 files now.
3. docs_publish.py puts the lane name and "see README" in the proofs index row of each folder it publishes, and uses "rewrite ... for clarity" as the commit subject for every docs lane.
4. publish_proof.py scrubs lab host names inside files but not in file names (see step 1).
5. Advisory 08 keeps its own MEDIUM rating, explained in the file, while the maintainers now label the issue P: critical. A re-rating is the priority judge's call; the file name stays.
6. The new FRED report EXP-U71 (`xen__x86-fred-pv-ibpb-entry`, in JUDGE-QUEUE items) and the heads#2280 pointer edit are not on the status page, which covers the 98 findings of SUBMISSION-GAP-20261217.
7. The grant-table workaround in NOTE-FOR-USER.md of KERNEL-GNTTAB-DEFERRED-20261217 (`panic-on-oops=0` for the Whonix disposable template) is not in WORKAROUNDS.md.

## Checks

- Reconciliation by script: 98 rows before and after; every heading count equals its rows, and every state sum equals the summary table; the same 98 titles; 14 rows moved, all of them planned.
- render_md.py --check: 0 errors on all 27 pages. Each page has the same number of warnings as on the base. Two existing long-row warnings (README rank 9 and the exp-u33 F01 row) changed only their character counts.
- style-check --kind issue: no new FAIL or WARN on any page against its base. Advisory 08 keeps its 43 earlier failures and 145 warnings, in text this patch doesn't touch. The README's 5 W11 warnings and the status page's 1 W11 warning (the `qubes-open` title) are earlier text the brief keeps.
- Element screenshots of every changed spot, 1280 and 390 px, light and dark (render/shots/, 96 images, contact sheets in render/). I looked at them, and the tables, `<br>` breaks, code spans and links render cleanly.
- Links: the new relative links resolve (proof folders present); the new external links were checked (GitHub items in the 14:45 snapshot, #6768 comment anchors from the API, xen-devel msg01346 and the SeaBIOS thread with HTTP 200).
- style-check on this SUMMARY.md, NOTES.md and PLAN.md reports model names, paths and host names. That is expected: these are internal lane records that are never posted.

## Council

| Item and round | Critic | Result | Outcome |
|---|---|---|---|
| round 1, plan | GPT 6.3 Astra (actual gpt-6.3-astra) | clean, 0 blocking, 9 non-blocking | all answered in round-1/RESPONSES.md; the rating-rule wording it proposed was rejected because it contradicts existing rows |
| round 2, prose, docs.patch | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 19 of 23 cuts taken, several adapted (cuts 1, 6, 10 and 12 rejected); reader point 5c led to S09 moving to fixed |
| round 3, prose, docs.patch | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 0 of 19 cuts taken (last allowed round; docs.patch is this round's artifact) |

RESPONSES.md of every round is in `/srv/lanes/council/DOCS-UPSTREAM-STATUS-20261217-1430/round-N/` on aws2 and `COUNCIL/DOCS-UPSTREAM-STATUS-20261217-1430/round-N/` on aws.

## Duplicates

This is a tracker docs edit, not a PR, issue, comment or mail. The only other unpublished docs patch on these pages is DOCS-README-STATUS-20261217, which this patch carries unchanged (see step 4). No judge-queue item was created.

## Model record

| Step | Model |
|---|---|
| Evidence checks, page edits, PLAN.md, NOTES.md, the three RESPONSES.md, commit-msg.txt and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) on every turn of this lane; no other model and no refusal fallback answered |
| Council critic: plan (round 1), cut and reader (rounds 2 and 3) | GPT 6.3 Astra (`openai/gpt-6.3-astra`, actual gpt-6.3-astra) |
| Carried patch (README rows 69, 148, 166 and the Wyng entry) | Claude Opus 5.5 in DOCS-README-STATUS-20261217, reviewed there by GPT 6.3 Astra |
| EXP-U36 proof folder | as its own record says: runs and README by Claude Opus 5.5, verdicts by GPT 6.3 Astra |
| Style, render, apply and reconciliation checks | style-check, render_md.py, git and scripts, no model |
