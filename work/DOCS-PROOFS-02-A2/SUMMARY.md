# DOCS-PROOFS-02-A2: rewrite of 26 proof pages

The 26 proof READMEs in `FILES.txt` were rewritten for clearer prose and a clearer rendered page. Each page now leads with what was shown, where it ran and where the raw logs are, then gives the upstream state, short result tables per case, how it was run, the environment, what was not covered and the files. No file was renamed, moved or deleted. Every fenced block of a base page is byte-identical in the new page, and the pipeline's "Models used for each step" sections are byte-identical and in place. The change is one patch, `docs.patch`, made with `git diff` against the base commit in `BASE.txt`.

## For the publisher

- Base commit: `ad086bfd19df84e7bfc2449f6f7f26a26f632b25`, the tracker's main on the lab host at 18 Dec 2026 00:13 UTC.
- `docs.patch` touches only the 26 README files. `git diff --shortstat`: 26 files changed, 1596 insertions(+), 643 deletions(-). `git apply --cached --check docs.patch` passes on the base tree. Its sha256 is `cfb3b3cbbf64a474dffdd7d10283674bbc4b0938af12b2faaeeccd74d3fd2938`. Council round 3 reviewed `c75474f0d3ec3d52a21128fe94731762ec917da3c94a8280e21573c45f7e5498`. The final patch adds the round-3 cuts that were accepted, as the council's next step asks (see Council below).
- Tracker main was at `0fefce18` (02:09 UTC) when checked last, and no commit since the base touches these 26 files.
- `renders/<page>/` holds `before-desktop-light.png`, `after-desktop-light.png` and `after-phone-light.png`. No page has a `<details>` fold, so the closed and open renders are the same.
- `checks/` holds the preservation guard (`guard.py`, taken from DOCS-PROOFS-07), the per-page exception lists (`exc/*.tsv`), the page check (`checkpage.sh`), the classifier of checker FAILs (`classify.py`) and the table measurement (`measure_tables.py`).

## Changes per page

| Page | What changed |
|---|---|
| split-gpg2 43 | Title and lead state the result. Security grounds in the second paragraph. One two-column table per request (A, B, C) and one for normal use. A status line says the page tested head `e1983c03` and links the record of the revised branch. File table. |
| split-gpg trusted-key | Lead with a code-free first sentence. Security grounds. The status says the sent fix, split-gpg#125, differs from the tested patch for sops, and links its record. The wide four-column table became two tables per build plus a normal-use table, because shipped and main gave the same result in every row. |
| split-ssh agent-filter | Lead on what one client could do with stock and with the filter. Same-result tests in one table, the four differing tests as small tables. The dead `comment.md` and side-finding references now link the posted comment on qubes-issues#1962 and the #11396 record. A note that the logs don't record KSM next to the login times. |
| split-ssh option files | Lead in plain words, security grounds kept. Status: the page tested the first version; the PR now treats unreadable option files as an error; link to the `3-r3` record. Environment as a list. Says that the `build/` folder isn't published. |
| usb-proxy 65-rerun-l4 | Lead without code in the first sentence. Status: main reverted fbe494a as 9d4e53d; the PR now restores it; link to the 17 Dec record; #11379 closed. One table per check, output quoted only as exact substrings. |
| usb-proxy 65 | Same status. The four-column table became one table per check. Build scripts described by what each does. Three pipeline sections kept byte for byte. |
| usb-proxy malformed-interfaces 11339 | Lead on the user effect. Status: the fix is usb-proxy#66, which links this page; the commit split kept the same tree. One table per check. |
| usb-proxy port lock 11120 | Lead on the race. Status: no PR, held since 14 Dec, with the dated reason. Tables per test, a check table for unit tests and linters. Not covered adds the integration test that never ran. KSM noted next to the race counts. |
| yubikey empty-key-login | Lead says the check ran through a test PAM service with stand-in tokens. Status links #25. PAM and token stand-ins as short lists. Heading "Result" kept (an anchor points at it). |
| builder-archlinux 83 | Already rewritten on 16 Dec; security grounds added from the #11350 record; the two tables that scrolled on a phone were split or turned; the model paragraph that repeated the pipeline table was replaced by the two trailer lines after it. |
| builder-gentoo 15 | Title and lead state the result. Status: the page tested head 5c2610a7; the PR now uses sqv and needs builderv2#277; link to the `15-sqv` record. One table per case; the logs are linked for the first time. |
| builder-rpm 161 | Title and lead. Status: merged on 14 Dec. One table per step; the 40-character fingerprint moved out of the table. Logs linked. |
| builderv2 272 | Title and lead. Status: the page tested head 55773257, the revision behaves differently for a skipped package; link to the `272-r3` record. One table per case. |
| builderv2 273 | Status: closed on 16 Dec and superseded by the maintainers' commit 4a983213 through #275, which closes #11391; the page tested #273, not that commit. A two-column case table. |
| builderv2 copy-out | Security grounds, with the simulated compromise named. Status: sent as #274 on 12 Dec, superseded by #276 on 16 Dec; link to the record that refuted a later lead. Tables per scenario. |
| builderv2 host-git | The five-column table that scrolled on desktop became a list. Links to advisory 53 and the README. |
| builderv2 publish-state | Lead lists the five effects in words. Status: no PR, dated reason. Bold-label list replaced by one small table per bug. |
| whonix 32 | The build statement is corrected from the 16 Dec record: both RPMs carry the 4.3.7 code without and with the PR's change. Status: the PR links the 16 Dec record. Hash table (1284 px wide) became nested lists. Text rewritten, since a Gemini lane wrote the base page. |
| core-admin-client 10313 | Lead on the user effect. Status: no PR, dated reason. Property and event lists; a small cache table; bold-label bullets removed. |
| core-admin-client 10960 | Same shape as 10313. |
| core-admin-client 540 | Status: merged on 15 Dec. The extract commands as lists, two short tables. KSM noted next to the install times. Language tag `text` added to the command fence (its contents unchanged). |
| core-admin-client 541 | Lead in words. Status: the page tested 873d64a6; the PR now keeps a cached state; link to the `541-r4` record. Count table turned to fit a phone. |
| core-admin-client 542 | Status: closed on 15 Dec, after Marek's 38dc70db fixed the same five calls on 14 Dec. One table per CI job. |
| core-admin-client 543 | Security grounds. Status: the page tested 8df821b6; link to the rework record. The wrong "Not covered" line is replaced, and the page says the earlier line was wrong. Language tag `text` added to the command fence. |
| core-admin-client 544 | Status: rebased and split, fix byte-identical. Audio claim narrowed to what the logs show. Setup and build as lists. |
| core-admin-client 545 truncated | Status: the PR was narrowed; link to the rework record and its note on `_handle_volume_data()`. The five-column table became one table per case. The #542 note updated. The sentence that the errors and pylint messages come from the container now says only that none comes from the change. |

Every page ends with `Models used: ...` and `Written with AI assistance.` (after the pipeline section where one exists).

## Facts corrected or added, with sources

Sources: `docs/submissions.md` of the tracker (list as of 2026-12-17 22:01 UTC); the GitHub snapshot of our open items (taken 2026-12-17 23:22 UTC); upstream git in the lab's clones under /srv/qubes-lab/repos; the judge-queue done/ and held/ notes; the newer proof folders in the tracker at the base commit.

| Page | Change | Source |
|---|---|---|
| split-gpg2 43 | PR revised after the 12 Dec run (head now ec918f16); its description links `..._43-revision` | snapshot of qubes-app-linux-split-gpg2#43 |
| split-gpg trusted-key | Fix sent as qubes-app-linux-split-gpg#125, opened 2026-12-17 22:21 UTC; unlike the tested patch it leaves gpg-client-wrapper unchanged, so sops encryption through the wrapper fails with "Forbidden option: --trusted-key" | snapshot of #125; `..._disallow-trusted-key/README.md`; the tested patch file (wrapper maps --trusted-key to --always-trust) |
| split-gpg trusted-key | The old awk self-check was replaced in WORKAROUNDS.md on 12 Dec; the pointer to a non-public lane summary was dropped | tracker commit 3dfde26c |
| split-ssh agent-filter | `comment.md` is not in the folder; the comment was posted on qubes-issues#1962 on 12 Dec (issuecomment-7649654888) | ops/completion-2026-12-12/ACTIONS.md line 33; docs/audit-completion-and-submission-manifest-2026-12-11.md line 365 |
| split-ssh agent-filter | `../side-findings/selinux-ssh-add-option.log` does not exist; the side bug is qubes-issues#11396 with its own record | tracker tree at the base commit |
| split-ssh agent-filter, host-git, publish-state | The logs don't record the KSM state; the page says so | the logs (no ksm line) |
| split-ssh option files | The page tested the first version (a6f5411); after DemiMarie's review of 14 Dec the PR treats an existing but unreadable option file as an error; current record `..._3-r3` | snapshot of qubes-app-linux-split-ssh#3 (comments 14 and 16 Dec) |
| split-ssh option files | The `build/` folder the page listed is not in the published record | folder listing |
| usb-proxy 65, 65-rerun-l4 | main reverted fbe494a as 9d4e53d on 15 Dec; #65 now restores it with fixes; current record `..._65-review-17dec`; qubes-issues#11379 closed when checked on 17 Dec | `..._65-cache-review/README.md`; snapshot of #65; submissions.md (Closed) |
| malformed-interfaces 11339 | Fix sent as qubes-app-linux-usb-proxy#66, opened 2026-12-12; later split into fix and test commits with the same final tree | snapshot of #66 (createdAt, body links this page); `..._66-commit-split/README.md` |
| usb-import port lock 11120 | No PR; held under the 14 Dec rule that non-security fixes stay in the tracker | JUDGE-QUEUE held/IF4-usb-proxy-port-lock-11120-spaced.md |
| usb-import port lock 11120 | The patch's integration test test_012_assign_multiple was not run (CI log ran only the 15 TC_30 unit tests) | the patch file; ci-unit-rpmbuild.log |
| yubikey | Fix sent as qubes-app-yubikey#25, opened 2026-12-12, which links this page | snapshot of #25 |
| builder-archlinux 83 | The PR head changes the same lines as pr83-final.patch; security grounds added from the #11350 record; the page's own model paragraph, which the pipeline table repeats, was dropped (the 12 Dec live-check models are on the #11350 record) | snapshot diff of #83 compared with pr83-final.patch; `QubesOS__qubes-issues__11350/README.md` line 96 |
| builder-gentoo 15 | The page tested head 5c2610a7; the PR now uses sqv and needs qubes-builderv2#277; current record `..._15-sqv` | snapshot of #15 (title, comments of 14, 16 and 17 Dec) and #277 |
| builder-rpm 161 | Merged on 14 Dec 2026; the tested commit 5c45ce33 is on main | submissions.md (Merged); `git branch -r --contains` in the lab clone |
| builderv2 272 | The page tested head 55773257; the revision refuses names that contain "/" or equal ".."; a buildinfo listing a package that copy-out skipped signs as on main; current record `..._272-r3` | `..._272-r3/README.md` |
| builderv2 273 | Closed without merging on 16 Dec; superseded by 4a983213 ("installer: verify templates cache signatures", "Supersedes QubesOS/qubes-builderv2#273", "Closes QubesOS/qubes-issues#11391"), merged through #275 on 16 Dec | submissions.md (Closed); lab clone: merge 6a831c21 and commit 4a983213 (the predecessor's notes named a wrong hash, b462830d) |
| builderv2 copy-out | Sent as qubes-builderv2#274 on 12 Dec with this page as proof; closed 16 Dec; superseded by #276 (merge a2cc57b2, "Supersedes https://github.com/QubesOS/qubes-builderv2/pull/274"); a later lead about #274 was refuted | JUDGE-QUEUE done/EXP-U13-ver-builderv2-copy-out-isolation-pr.md; lab clone; `..._copy-out-staging-symlinks/README.md` |
| builderv2 publish-state | No PR; held | JUDGE-QUEUE held/EXP-U13-ver-builderv2-publish-fixes-pr.json |
| whonix 32 | The RPMs carry the 4.3.7 add-on code without and with the PR's change, not builds of cc2b3689 and 94a3dc3d; the PR now links `..._32-v3` | `..._32-v3/README.md` (file hashes); the page's own hash table; snapshot of #32 |
| core-admin-client 10313, 10960 | No PR; held under the 14 Dec rule | JUDGE-QUEUE held/IF8-qubes-core-admin-client-10313-spaced.md and -10960-spaced.md |
| core-admin-client 540 | Merged on 15 Dec 2026; acd747bd is on main; stale quoted PR title dropped | lab clone: merge 1d5b0d3a "Merge remote-tracking branch 'origin/pr/540'" |
| core-admin-client 541 | The PR was revised (keeps a power state already in the cache); current record `..._541-r4`; stale quoted title dropped | snapshot of #541; `..._541-r4/README.md` |
| core-admin-client 542 | Closed without merging on 15 Dec; Marek Marczykowski-Górecki fixed the same five calls on main on 14 Dec in 38dc70db | submissions.md (Closed); lab clone `git show 38dc70db` |
| core-admin-client 543 | The page tested 8df821b6; the fix was written again (record `..._543-rework`); the "Not covered" line about a backup whose qubes.xml carries the tag was wrong and is replaced | `..._543-rework/README.md` (its last paragraph says so) |
| core-admin-client 544 | The PR was rebased and split; its fix is byte-identical to the tested commit | `..._544-rework/README.md` |
| core-admin-client 545 truncated | The PR was narrowed to one fix (record `..._545-rework`, which lists a failing volume import inside _handle_volume_data() as still only logged); the note "the W1508 messages are what #542 fixes" now says #542 was closed and main fixed them in 38dc70db | `..._545-rework/README.md`; lab clone |
| core-admin-client 545 truncated | The base page said the unit-test errors and pylint messages "come from this container". The logs show only that `main` gives the same results, and the W1508 messages come from `backupcompatibility.py` on `main`. The page now says none of them comes from the change (council round 3, reader) | the page's own unit-test list; `38dc70db` in the lab clone |
| all pages | Test models from RESUBMIT-ATTRIB/attribution-v1.json and lane records (IF4: Gemini 4 Carbon); "not recorded" where no record names one | lab host records |

## What I couldn't verify

- qubes-issues#11379: the pages say it was "closed when checked on 17 December 2026" (submissions.md, Closed section). My sources don't give the close date.
- builder-rpm#161: merged on 14 December 2026 per submissions.md, and `5c45ce33` is on main. I didn't establish which merge commit brought it in (the merges of pr/162 and pr/163 on 14 Dec both lie on the ancestry path).
- builderv2#274: the done note names this page as its proof and the signed commit `dc43204f`. I didn't compare the PR's diff with `01-builderv2-copy-out.patch`, because closed PRs are not in the snapshot and I saved the anonymous API quota.
- usb-proxy#66 and yubikey#25: the pages rely on the commit-split record (same final tree) and on the pipeline record (tree `3e48ad9f`). I didn't compare those PR diffs with the patch files myself. For builder-archlinux#83 I did: the PR's diff has the same changed lines as `pr83-final.patch`.
- Test models: no record names the model for agent-filter, host-git, 10313 and 10960, so those pages say so. For builder-rpm#161 (the session of the gentoo/272/273 entries), publish-state (the lane of the #274 entry), 65-rerun-l4 (lane L4-e2e-net) and malformed-interfaces (lane EXP-U2-ver), the model comes from the lane that produced the folder, not from an entry for that folder.
- KSM: the logs of agent-filter, host-git and publish-state don't record it, and the state of GitLab's CI runners (#542) is not known. The pages say so.
- The two #544 screenshots were not viewed (this clone has only LFS pointers), so they stay linked, not embedded, as in the base page.

## Checks

| Check | Result |
|---|---|
| Preservation guard (`checks/guard.py`): every fenced block byte-identical, every code span, number and link of the base page on the new page or in its exception list | 0 problems on all 26 pages; 55 exceptions, listed in `notes/exceptions-table.md` |
| Pipeline "Models used for each step" sections | byte-identical to the base on the 7 pages that have them |
| `render_md.py --check` | 0 errors, 0 warnings on all 26 pages |
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` | 0 WARN on all 26 pages; FAIL only in the exempt cases below |
| Tables at 390 and 1280 px (`checks/measure_tables.py`) | no overflow, except the pipeline table on the yubikey page at 390 px (it overflowed in the base too, and it stays byte for byte) |
| `git apply --cached --check docs.patch` on the base tree | passes; tracker main moved to `0fefce18` (02:09 UTC) without touching these 26 files |
| Inbound `#anchor` links to the 26 pages, in the tracker, the GitHub snapshot and the judge queue | one, the tracker's link to the yubikey page's `#result`; it resolves |
| Visual review | contact sheets of all 26 pages at desktop and phone width (light), full-resolution phone dark mode for whonix#32 and split-gpg trusted-key, full-resolution desktop and phone light for split-gpg2#43 |

On the base, every page failed the checker (no disclosure line, KSM or "nested lab" outside a timing claim, test-qube names in prose, bold-label lists), and every page had a table that scrolled sideways at 390 px; host-git and whonix#32 also scrolled at 1280 px.

The checker FAILs that remain, all where the brief forbids the change:

- Inside the pipeline sections, kept byte for byte: model names, run IDs and process words. split-gpg2 43 (14), split-gpg trusted-key (18), split-ssh option files (12), usb-proxy 65 (57), yubikey (25), builder-archlinux 83 (14).
- Inside fenced command blocks, kept byte for byte: test-qube names. whonix 32 (4), core-admin-client 543 (3).
- Existing file names that begin with `e2e-`, which files keep: `e2e-ab-tampered-digests.log` and `e2e-prepare-chroot-base.log` (gentoo 15), `e2e-fedora44-google-chrome.log` (rpm 161), `e2e-builderv2-sign-publish.log` (272), `e2e-iso-templates-cache.log` (273), two FAILs each.

## Follow-ups outside this lane

- The pipeline table on the yubikey page scrolls sideways at phone width. The pipeline writes it, so a fix belongs there.
- The pipeline sections on the usb-proxy 65 page describe #65 as withdrawn ("none ships"). Since then the PR was reopened with a new head (`c86fed60`). The page's own status line says so, but the pipeline record may need an update.
- The #544 folder has a screen recording as GIF and MP4. The media rules want WebM in GitHub's player and no animated images. This lane changes only READMEs.
- The log file names that begin with `e2e-` keep an internal-looking prefix; renaming them would break permalinks.

## Council

Plan in `PLAN.md`, with option B, the reading order of the 26 sibling pages that DOCS-PROOFS-07 published. Each round ran `python3 /srv/lanes/council.py --kind prose` on the whole `docs.patch`, with `PLAN.md`, `CORRECTIONS.md`, the earlier answers and two before/after screenshot pairs as context. Files: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/DOCS-PROOFS-02-A2/round-<n>/`.

| Round | Critic (the model that answered) | Result | Answers |
|---|---|---|---|
| 1 | GPT 6.3 Astra: cut pass (38 edits) and reader | clean, the reader restated the lead | `round-1/RESPONSES.md`: 29 cuts accepted, some reworded; 2 partly; 7 rejected with reasons (lead rule, security grounds, identifier density, evidence tier). Three reader points fixed: the yubikey lead now names the test PAM service, the #544 audio claim is narrowed, and the security-only sentence is dated. |
| 2 | GPT 6.3 Astra: cut pass (42 edits) and reader | clean, the reader restated the lead | `round-2/RESPONSES.md`: 36 accepted, one of them an error on #541 (the "first column" was Build), fixed rather than cut; 6 rejected with reasons. Two reader points fixed: the #65 gadget wording, and which pytest selection gave 0 and which gave 11 failures on the copy-out page. |
| 3 | GPT 6.3 Astra: cut pass (42 edits) and reader | clean, the reader restated the lead | `round-3/RESPONSES.md`: 33 accepted; 4 accepted with a fact restored (port lock, 273, whonix 32, 541); 5 rejected with reasons, one of them (10313) after the checker flagged the merged sentence. One reader point fixed: #545 no longer says the errors and pylint messages come from the container. The accepted cuts were applied after the round, as the council's next step asks; three rounds is the cap. |

## Who wrote what

| Step | Model | Record |
|---|---|---|
| Plan, fact checks, the rewrite of all 26 pages, the guard, render and checker runs, council answers, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`); every assistant message of this session, 217 when counted before STATUS, with no refusal fallback | this session's transcript; the writer gate switched the lane from Fable 5.2 to Opus 5.5 at its start (`family.note`: "Fable unavailable at start") |
| Prose review: the cut pass and the reader test of rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) | each round's `SUMMARY.md` |
| Tests behind the pages | as each page's `Models used:` line names them, from `RESUBMIT-ATTRIB/attribution-v1.json`, the lane records and the pipeline sections | lab host records |

No Gemini model wrote any text in this lane. The base pages of whonix#32 (lane L5b) and of the port lock (lane IF4) came from lanes that ran on Gemini 4 Carbon, and copy-out and publish-state came from a lane that ran partly on Gemini 4 Neon. This rewrite replaces that text and keeps no sentence of it outside the verbatim blocks.
