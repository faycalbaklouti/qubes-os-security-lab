# DOCS-REFRESH-20261219-0317: summary

The tracker's user-facing pages now show the state of 19 December 2026, about 03:55 UTC. `docs.patch` changes 11 files against the published tracker `main` `57fbf4e70` (BASE.txt). marmarek merged five of the audit's `qubes-core-admin-client` pull requests into `main` (#544 to #548, among them the `sec:low` fix #546), which closed our qubes-issues#11402 and the user reports #10926 and #9890; no R4.3 package has them yet. The pages now say so. They also carry the split-ssh#3 revision for DemiMarie, the new `openqa-pending` state of #543 and marmarek's mention on #11422. Three pages that still described #545 as it was before its rework of 16 December are corrected, and they say which failure the merged code still only logs. Two older errors next to these items are fixed: qubes-core-admin#1010 listed as open in WORKAROUNDS §3 and advisory 02, and two outdated tags in advisory 02. Nothing was pushed, posted or mailed.

## Publish

- The docs loop publishes this lane with `docs_publish.py`. The base is the lab checkout's HEAD and its `origin/main` at 03:20 UTC, `57fbf4e70` (02:05:26 UTC); the checkout's local `main` branch is stale (16 December) and was not used. At 04:11 UTC the lab tracker's HEAD was `3e8165c89`; the commits after the base change only `ops/` and `work/`, and `git apply --check` passes there.
- The push gate `verification/maintainer-triage/check_index.py` passes with the patch applied: "PASS: 89 linked issues (including log-only #9084), 7713 local review links present, GUI fix coverage truthful" (the same on the base). `pytest -q test_index.py`: 14 passed on both.
- No proof folder needs publishing: the two proof folders of the window (`QubesOS__qubes-issues__11378-one-service-rule`, `d09fde634`, and `QubesOS__qubes-app-linux-split-ssh__3-r4`, `85aed352a`) are in the tracker with their index rows.

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt, byte for byte the input of the last council round (sha256 `55fb3e2b1080143bc569b6b6620c96b4cbedaa7bfee5b83481b9cedd54f49416`) |
| `BASE.txt`, `FILES.txt` | Base commit and the 11 changed files |
| `PLAN.md` | The problem, options A to C, and the choice with its evidence |
| `NOTES.md` | The source and check time of every new fact, and the check results |
| `renders/<file>/before/`, `renders/<file>/after/` | For each changed file: `desktop-light.png` before and after, `phone-light.png` before and after, and `desktop-dark.png` after (full pages, 1280 and 390 px, capped at 16000 px) |
| `renders/changed-spots/` | Close-ups of every changed spot after the last edit, in light and dark at desktop and phone width (only light for the one-line spots), and the count table of UPSTREAM-STATUS.md before and after |

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | New entry "19 December 2026": the five merged pull requests in a table with what each fixes and the issue each closed, and that no R4.3 package has them (the latest R4.3 client, 4.3.36, predates them). The user reports #10926 and #9890 are named in code, not linked: the push gate allows links only to the audit's own issues and an allow-list of other people's, and the README names `qubes-issues#6829` the same way. Status dates moved to 19 December after the same checks: section 1's "Issue and PR status checked", the package line of section 1a's step 2, section 1b's "(checked ...)" and the index row of the upstream-status page | GitHub API `merged_at` 2026-12-19T00:15:13Z and `merged_by` marmarek for all five; the merge commits on upstream `main`; the three issues closed as completed at 00:15:12 to 00:15:14 UTC; `release4.3` head `57a4b6c` "version 4.3.36"; the R4.3 dom0 repository listings; the rework records of #544, #545, #547 and #548 and the `546-r3` record; docs/submissions.md of 01:18 UTC for every item of sections 1, 1b and 1c |
| advisories/UPSTREAM-STATUS.md | Opening: GitHub checked again on 19 December at 02:52 UTC. `qvm-template` (#546) moves to a new section "Low: fix merged, not released". The restore-tag finding (#11358, #543, #1032) moves from "Low: no reaction yet" to "Low: fix under review" with marmarek's `openqa-pending` label of 18 December. Counts: fix merged, not released 3 → 4; no reaction yet 54 → 53; every section still adds up to 104. split-ssh: "No revision yet." becomes the 18 December revision and reply. #11422: marmarek mentioned valpackett (triage, so it stays under no reaction yet). The qubes-ansible item names its takeover instead of "The same takeover", which had lost its referent. The disclosure sentence now covers this update too | GitHub API timeline of #543; GITHUB-SNAPSHOT of 02:52:31Z; JUDGE-QUEUE/done/REV-SPLITSSH3-DEMI-20261218-PR-3.md; advisory 87 |
| advisories/02-.../12-LOW-backup-restore-gpt-and-salt-update-error-handling.md | Status date 15 → 19 December. Upstream row: "A pull request merged on 19 December 2026 fixes one part." Upstream section: #545 merged and closed #11402; a restore now exits with an error if archive extraction or the data import process fails; the import of a qube's volume catches its own errors, so with a successful `tar` a failed volume import is still only logged; no R4.3 package; the live runs tested the versions of 12 December, which also had the scrypt, `qubes.xml` and missing-volume checks; the rework record is linked | merge commit `d065459` and its message; `_handle_volume_data()` at merge commit `eef200f` (`except Exception`, `log.error`); the rework record's "Not covered"; the truncated-chunks record (the 12 December `raise`) |
| advisories/02-.../33-MEDIUM-OPTIN-split-ssh-...md | Fedora section: the pull request reads the option file whenever it exists, treats an unreadable one as an error, and the 18 December revision moved key loading into one Python program shared by the service and `split-ssh`. The live-test paragraph now gives the results of that revision with its proof link. They include the lifetime key, which the base sentence said the earlier report didn't list. Upstream table: date 18 → 19 December, split-ssh cell "revised on 16 and 18 December 2026". Model line names this update | the done note, the posted body and reply, proofs/QubesOS__qubes-app-linux-split-ssh__3-r4/README.md |
| advisories/02-.../61-MEDIUM-core-qubes-...md | Upstream table date 17 → 19 December. Row 4 by sub-finding: the inner `tar` errors, #11402, closed by the merge of #545; the missing archives, #11383 (`P: default`), open, since #545 no longer checks for them; the `scrypt` parameters, #11401 (`P: minor`), open. Reference links keep the row under 400 characters. Model line names this update | docs/submissions.md; proofs/QubesOS__qubes-issues__11383/README.md; GitHub API timeline of #11401 |
| advisories/02-.../02-MEDIUM-paranoid-backup-restore-...md | "All items in this table except `#1010` were open on 19 December 2026." Tags of #11358 and #543 `bug:mid` → `sec:low`. #1010's row: "closed on 16 December". The two sentences that said #1010 "needs a rework before it can be merged" and that the #1032 proof "does not test that combination" now give what the tag-protection proof says today and why the audit closed #1010, with the closing comment linked | JUDGE-QUEUE/done/RESUBMIT-V3-core-admin-5-PR-1010.md and the posted comment; the tag-protection proof, line 89; docs/submissions.md |
| advisories/WORKAROUNDS.md | §3 Permanent fix: three fix PRs are open, and the audit closed #1010 on 16 December, with the reason and the closing comment; its table row is gone | the same |
| docs/uncovered-territories-coverage-2026-12-12.md | Status paragraph: #546 and #545 merged by 19 December. U8-04 row: "`[bug:low]`, merged on 19 December without the check for a failed volume import" (was "PR keeps `[bug:mid]`") | GitHub API; merge commit `eef200f`; the #545 rework record |
| patches/verified/ecosystem-xenstored-20261211/README.md | Date 18 → 19 December; patch 15 (#545) "merged on 19 December" (was "open") | GitHub API |
| patches/verified/ecosystem-xenstored-20261211/qubes-core-pr-queue/README.md | Patch 01, sent as #544, "which marmarek merged on 19 December 2026" (was "which is open") | GitHub API |
| proofs/QubesOS__qubes-issues__11401/README.md | "Fix: #545" was wrong since 16 December: the fix was part of #545 until it was narrowed to #11402, and no pull request fixes #11401 now | GitHub API timeline of #11401 (cross-references only #11383, #545 and #11402); the #11383 proof page |

## Not changed, with the reason

- SECURITY.md and README section 1a's bulletin table: no bulletin, XSA or package moved. At 03:5x UTC the R4.3 dom0 `current` repository still had Xen 4.19.6-7, `qubes-gui-daemon` 4.3.20, `qubes-db` 4.3.3 and none of the QSB-129 kernels; qubes-secpack `main` is `32b11ee0` (QSB-132); the newest XSA is XSA-552. Only the date of the package line in step 2 moved.
- Advisories 16 and 50 and the #11378 and #262 proof pages call #11378 and #262 open with `P: default`, which is still true; none of them shows the tag that changed to `bug:low`.
- The older split-ssh proof pages (`3-r3`, `selinux-option-files`) describe the revisions they tested; the proof index and the pull request link the new `3-r4` record (PLAN option C, not taken).
- The proof pages of #544 to #548 state no pull request state. The #11402 proof page's "Fix: #545" is still true.
- Dated records stay as written: the README's "Final completion wave and live check of open PRs (12 December 2026)" and the advisory index's 12 December entry describe a live check of pull requests that were open then.
- WORKAROUNDS.md has no section about the merged fixes, and no new workaround exists.
- docs/submissions.md is regenerated every 4 hours by a tool; the advisory index's "Status changes by date" ends on 12 December by design.

## What I couldn't verify

- Replies to private reports (Xen and SecureDrop security teams) and list mail since the upstream-status page's mail check of 18 December 05:57 UTC: this lane can't read the audit's inbox, and the page keeps that time for mail.
- Maintainer activity after the snapshot of 02:52 UTC, apart from the anonymous API reads of the five merges, the three closed issues and the timelines of #543 and #11401 (03:4x to 03:5x UTC).
- Whether an R4.4 package with the merged fixes exists: the R4.4 repository listing returned nothing to my request. The pages claim only the merge into `main` and that no R4.3 package has them.

## Owed to maintainers

None new. marmarek's comment on #11378 (22:10 UTC) got our reply at 22:49 UTC, and DemiMarie's on split-ssh#3 got the revision and reply at 23:51 UTC. marmarek's "FYI @valpackett" on #11422 asks nothing of us.

## Follow-ups

1. For the orchestrator: qubes-issues#11383 and #11401 still carry the `pr submitted` label, but no pull request of ours fixes them since #545 was narrowed on 16 December and merged on 19 December. The tracker pages now say so; whether to tell the maintainers on those issues is not a docs decision.
2. The failed volume import that the 12 December commit caught (U8-04) is not in the merged #545. It is a non-security bug found by code analysis, so it stays a tracker note, now recorded in advisory 12 and on the coverage page.
3. Base findings kept, outside this edit: the coverage page's 2 style failures are false positives (the dnf version `<public-ip>` read as an IP address, the proof folder name `linux__xen-net__e2e-2026-12-12` read as a lab qube name); the #11401 proof page's 19 failures come from its model table, which names models outside the model line, and need a rewrite of that table.
4. The previous refreshes' follow-ups still stand: proofs/README.md's base failures and table width, and proof folders published inside a findings commit get no index row.

## Checks

| File | style-check, base → after (failures/warnings) | render `--check`, base → after (errors/warnings) |
|---|---|---|
| README.md | 0/4 → 0/4 | 0/12 → 0/12 |
| advisories/UPSTREAM-STATUS.md | 0/1 → 0/1 | 0/0 → 0/0 |
| advisory 12 | 0/3 → 0/3 | 0/0 → 0/0 |
| advisory 33 | 0/18 → 0/17 | 0/0 → 0/0 |
| advisory 61 | 0/9 → 0/9 | 0/2 → 0/2 |
| advisory 02 | 0/4 → 0/4 | 0/1 → 0/1 |
| advisories/WORKAROUNDS.md | 0/2 → 0/2 | 0/8 → 0/8 |
| coverage page | 2/5 → 2/5 | 0/7 → 0/7 |
| patches README | 0/6 → 0/6 | 0/13 → 0/13 |
| qubes-core-pr-queue README | 0/23 → 0/23 | 0/0 → 0/0 |
| #11401 proof page | 19/0 → 19/0 | 0/0 → 0/0 |

- style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Diffed finding by finding with line numbers ignored, no file gains a finding; advisory 33 loses one warning (W11, the rewritten sentence). Every warning left is on the base, outside the changed lines; follow-up 3 explains the base failures.
- The first patched run of the push gate failed with `unexpected=[9890, 10926]`, because the README linked two issues of other people; it passes since they are named in code.
- Renders: full pages before and after for all 11 files, and close-ups of every changed spot after the last edit. I looked at the README entry (desktop light and dark, phone), the UPSTREAM-STATUS count table before and after and its moved items (desktop, phone), advisory 12's Upstream paragraph (desktop, phone), advisory 33's two paragraphs and table, advisory 61's row 4 (desktop, phone), advisory 02's table and paragraph (light, dark), WORKAROUNDS §3, the coverage paragraph and row, and the #11401 line (phone). Everything reads well at both widths; the new README table wraps cleanly on a phone.
- The added lines name no lab host, IP address, instance or internal lane or item ID.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, docs.patch, with PLAN.md, NOTES.md and two close-ups as context | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 6 of 14 cuts taken (2 adapted), 8 rejected (3 are existing text outside the update). The reader found two real problems, both fixed: the merged #545 doesn't catch a failed volume import (advisory 12 and the U8-04 row now say so), and the qubes-ansible item had lost its referent. The stale #1010 sentences of advisory 02 were rewritten |
| 2 | prose, docs.patch, with the round-1 answers | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 6 of 11 cuts taken (1 adapted, to keep the `sys-audio` example), 1 replaced by a sentence that answers the reader, 4 rejected. Advisory 12 now says why a failed volume import is only logged, which the reader asked |
| 3 | prose, docs.patch, with the round-2 answers | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 0 of 9 cuts applied: last round, and docs.patch is its input byte for byte; four repeat earlier rejections, none corrects a fact |

Round 1 also served as the plan review, with PLAN.md as its context, as in the previous refreshes. `git diff --shortstat` went from 11 files changed, 65 insertions(+), 37 deletions(-) to 66 insertions(+), 38 deletions(-) in round 1 (advisory 12's sentence on volume imports) and stayed there. The rounds and every RESPONSES.md are in `/srv/lanes/council/DOCS-REFRESH-20261219-0317/round-N/` on aws2 and `COUNCIL/DOCS-REFRESH-20261219-0317/round-N/` on the lab host.

## Duplicates

This is a tracker docs edit, not a PR, issue, comment or mail, so no judge-queue item was created. The previous refresh is published (`5796efe34`), and no other docs lane has worked since then.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, code reading of the merged #545, every page edit, PLAN.md, NOTES.md, the three RESPONSES.md and this summary | Claude Opus 5.5 (`ai-gateway-anthropic/claude-opus-5-5`: PI_MODEL of the session; all 91 assistant messages of the transcript at 04:11 UTC; the writer gate moved the lane from Fable 5.2 to Opus 5.5 at start, family.note 03:17:53Z; no refusal fallback answered any turn) |
| Council critic (cut and reader), rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Style, render, gate and apply checks | style-check, render_md.py, check_index.py and git; no model |
