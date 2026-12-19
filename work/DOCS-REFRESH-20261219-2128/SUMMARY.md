# DOCS-REFRESH-20261219-2128: summary

The tracker's user-facing pages now show the state of 19 December 2026 at about 22:10 UTC. `docs.patch` changes 7 files against the lab tracker's `main` `5672ecd2b` (BASE.txt). Three things changed what the pages say. marmarek merged our Arch Linux builder fix QubesOS/qubes-builder-archlinux#83 (`sec:high`) at 18:15:55 UTC, and no template built with it is published yet. He requested changes on the companion fix for installed templates, QubesOS/qubes-core-agent-linux#712, at 18:06:31 UTC. maiska merged our documentation fix QubesOS/qubes-doc#1787 (`sec:low`) by hand into `main` and `r4.3` and closed the pull request at 16:14:41 UTC, and doc.qubes-os.org already shows the fixed rules. Nothing was pushed, posted or mailed.

## Owed to maintainers (do these first)

Each needs a lane of its own with `"priority": "maintainer"`. This docs lane wrote no reply, and the snapshot of 21:01:28 UTC shows no answer from us on any of them.

1. **QubesOS/qubes-core-agent-linux#712** (`sec:high`, open). marmarek requested changes on 19 December at 18:06:31 UTC, with one inline comment at 17:55:52 UTC on `archlinux/PKGBUILD.install`: "Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?" New.
2. **fwupd/fwupd#11617** (`sec:low`, open). hughsie, 19 December 15:23:37 UTC, on the amount of Qubes code and the `jcat-tool verify` step. Carried over from the previous refresh.
3. **QubesOS/qubes-core-admin#1047** (draft, `perf:low`). ben-grande's questions of 19 December 13:44:11 UTC on the benchmark method. Carried over from the previous refresh.

marmarek also commented on QubesOS/qubes-core-admin#1045 (`bug:mid`) at 18:24:00 UTC: "Generally, I prefer minimal fix for stable branch, so this one looks okay, even if introduces a delay in this corner case (not a common one)." It asks nothing.

## Publish

- The docs loop publishes this lane with `docs_publish.py`, as it did for the previous refresh. The base is the lab checkout's HEAD and its `origin/main` at the start, `5672ecd2b` (21:27:31 UTC, a mirror of two `work/` paths). At 22:11 UTC the lab HEAD was `d37f2ebe5`, which changed only this lane's mirrored council files under `work/`, and `git apply --check` passes there.
- The push gate `verification/maintainer-triage/check_index.py` passes with the patch applied: "PASS: 89 linked issues (including log-only #9084), 7737 local review links present, GUI fix coverage truthful". `pytest -q test_index.py`: 14 passed.
- No proof folder needs publishing: no proof folder was added in this window.

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt, byte for byte the input of the last council round |
| `BASE.txt`, `FILES.txt` | The base commit and the 7 changed files |
| `PLAN.md` | The problem, options A to D, the category decisions and the choice with its evidence |
| `NOTES.md` | The source and check time of every new fact, the base checks and the last look before delivery |
| `renders/<file>/before/`, `renders/<file>/after/` | For each changed file: `desktop-light.png` and `phone-light.png` before and after, and `desktop-dark.png` after (full pages at 1280 and 390 px, capped at 16000 px) |
| `renders/changed-spots/` | Close-ups of the twelve changed spots, before and after, in light and dark at desktop and phone width |
| `base-checks/`, `after-checks/` | style-check and render `--check` output of each file, before and after |
| `counts.py`, `crop.py`, `pkg.sh`, `spots.json` | The read-only scripts behind the checks, and the close-up tool |
| `council-round1.log` to `council-round3.log` | The council runs; the rounds and their answers are in `COUNCIL/DOCS-REFRESH-20261219-2128/round-N/` |

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | The 19 December entry opens with a new paragraph: "New Arch Linux template builds no longer contain the pacman master secret key, because marmarek merged our fix" #83, "No template built with it is published yet, so even new installs need the re-key steps in" WORKAROUNDS.md §20, and marmarek's review quote on #712. The next paragraph starts "He also merged five of our pull requests" (was "marmarek merged five"). A new paragraph after the client table: "maiska merged our documentation fix" #1787 "by hand, so GitHub shows the pull request as closed. The single-port firewall recipe on doc.qubes-os.org now restricts its policy rules to port 444 in R4.3 and the latest version." In the ranked row of the Arch key, the fix column reads "#83 (merged on 19 Dec 2026, no template built with it yet)" and "#712 (open, changes requested)" (was "PRs #83 and #712 (open)") | anonymous API `pulls/83` and its reviews; snapshot review of #712; anonymous API `pulls/1787`, its comment and the two commits; doc.qubes-os.org; the yum.qubes-os.org template listing |
| advisories/UPSTREAM-STATUS.md | The opening adds the 21:37 UTC GitHub check. The Arch key row (High: fix under review) adds: "On 19 December marmarek merged the builder fix, so new template builds leave the key out. No template built with it is published yet. The same day he requested changes on the fix for installed templates:" and the quote. The #1787 row moves from "Low: no reaction yet" to "Fixed upstream": "maiska merged the fix by hand on 19 December into `main` and the R4.3 branch, so GitHub shows the pull request as closed. doc.qubes-os.org shows the fixed rules for R4.3 and the latest version, so no release is needed." Counts: fixed upstream 12 to 13, no reaction yet 51 to 50; "Low" 37 to 36, "Low: no reaction yet" 28 to 27; the total stays 104 | the same sources; the page's state definitions and its builderv2 row (see Categories) |
| advisories/WORKAROUNDS.md | §20 "Permanent fix": "Two fix PRs are open." becomes "On 19 December 2026 marmarek merged the fix that keeps the key out of new template builds, but no template built with it is published yet. So run the workaround above on new installs too. He requested changes to the still-open fix for installed templates that day." | the same sources |
| advisories/02-outside-threat-model-worth-fixing/README.md | The status line of ranked row 1: "_Fix for new builds merged, no fixed template published yet; a self-check and keyring steps exist._" (was "_Fix proposed, not merged; ..._") | the same sources |
| advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-...md | Status table date 18 to 19 December 2026. "Shown by" no longer says "Not under Qubes.": it adds "On 12 December 2026 also the published R4.3 template on bare-metal Qubes OS 4.3.2" with a link to the #11350 record. Upstream row: "#11350 and #712 are open. #83 was merged on 19 December 2026". "Fix and upstream" adds the merge, the newest template (`4.3.0-202608190001` in `templates-community-testing`) and the review quote. The model line adds "GPT 6.3 Astra reviewed the 19 December fix state." | the same sources; proofs/QubesOS__qubes-issues__11350/README.md ("The run was on Qubes OS 4.3.2 on physical hardware, on 12 December 2026") |
| proofs/QubesOS__qubes-doc__security-pages-4.3.2/README.md | Row 01: "merged by hand on 19 December 2026" (was "open"); "The status is as of 19 December 2026." #1788 in row 02 is still open (snapshot of 21:01:28 UTC) | the #1787 sources; snapshot |
| proofs/QubesOS__qubes-doc__connecttcp-single-port/README.md | "and open on 18 December 2026" becomes "and merged by hand on 19 December 2026" | the #1787 sources |

## Categories

- #1787 is "Fixed upstream". The page defines that state as a fix "in something users can install", and it already lists QubesOS/qubes-builderv2#276 there with "The builder runs from its git tree, so no package release is needed." The published documentation shows the fix for R4.3 and the latest version, so readers get it without a release. The row says so ("so no release is needed"), which answers the round-1 reader's question about the definition.
- The Arch key stays under "High: fix under review". Its fix has two parts. The part for new builds (#83) is merged, but no template built with it is published, and the part for installed templates (#712) has changes requested. "Fix merged, not released" would hide that the fix for existing templates is still under review.

## Not changed, with the reason

- marmarek's comment on QubesOS/qubes-core-admin#1045 (18:24 UTC): no page tracks the review state of #1045. The backport page that links it describes a held branch, which is unchanged.
- besendorf's "This is fixed upstream now" on QubesOS/qubes-issues#11425 (20:29 UTC): not verified (see below), so the README's 18 December paragraph and WORKAROUNDS.md §26 stay as they are.
- The codecov comment on qubes-core-admin#1048, the update of ben-grande's own draft qubes-core-admin#921, and the updates at about 18:01 UTC of the five `openqa-pending` pull requests: no new comment or review, and the labels are unchanged.
- The advisory index's history row for advisory 53 names #83 without a state, so it is still true. The #83 proof page and the one-port record of #1787 have no status line, as in the previous refresh's precedent for #11617. The #712 proof pages say it "is open on 18 December 2026", which is still true.
- docs/submissions.md is generated. Its 18:40 UTC run already lists #83 as merged and #1787 as closed.
- Packages, bulletins and XSAs: unchanged (NOTES.md). README section 1a stays correct.

## What I couldn't verify

- besendorf's "This is fixed upstream now" on #11425. Arch's xorg-server is still 26.1.0-4 with the new ABI versions, qubes-gui-agent-linux#282 is open, and `release4.3` and `main` of qubes-gui-agent-linux haven't moved. besendorf has no member association and wrote #282.
- maiska's role. Her comment has the author association CONTRIBUTOR, and the two signed commits on `main` and `r4.3` are hers. The pages name her without a role.
- Mail and private reports after the upstream-status page's mail check of 18 December 05:57 UTC: this lane can't read the audit's inbox. The page keeps that time for mail.

## Follow-ups

1. When a template built with #83 is published (a `qubes-template-archlinux` newer than `4.3.0-202608190001`), the README row, the folder 02 status line, advisory 53 and WORKAROUNDS.md §20 need the new state. "So run the workaround above on new installs too" then no longer holds for that version.
2. When #712 moves on (a revision, a review, a merge or a close), the same pages and the upstream-status row need the next state.
3. If besendorf's note on #11425 is confirmed, the README's 18 December paragraph and WORKAROUNDS.md §26 need the change.
4. Advisory 53's lead paragraph still names only the container run ("It was shown on the files of the published R4.3 template RPM in an Arch Linux container"). The status table now names the bare-metal run of 12 December too.
5. Base findings kept, outside this edit: the warnings listed under Checks are unchanged from the base.

## Checks

| File | style-check, base to after (failures/warnings) | render `--check`, base to after (errors/warnings) |
|---|---|---|
| README.md | 0/4 to 0/4 | 0/12 to 0/12 |
| advisories/UPSTREAM-STATUS.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/WORKAROUNDS.md | 0/2 to 0/2 | 0/8 to 0/8 |
| advisories/02-outside-threat-model-worth-fixing/README.md | 0/0 to 0/0 | 0/12 to 0/12 |
| advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-...md | 0/78 to 0/78 | 0/1 to 0/1 |
| proofs/QubesOS__qubes-doc__security-pages-4.3.2/README.md | 0/1 to 0/1 | 0/1 to 0/1 |
| proofs/QubesOS__qubes-doc__connecttcp-single-port/README.md | 0/4 to 0/4 | 0/0 to 0/0 |

- style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Compared finding by finding with line numbers ignored, no file gains or loses a warning. The added findings are low-level notes only. The first is "is published" (S3), a passive whose subject is the topic, on five pages. The second is "pacman master secret key" (S10) in the README, the tracker's term for the key everywhere else.
- Warnings my first drafts added, and what fixed them: two identifier-density warnings (W11), on the README's #1787 sentence and the moved upstream-status row, each with three backticked names. I dropped the branch names from the README and named the R4.3 branch in words on the upstream-status page. A long model line in advisory 53 (S6) is now split into two sentences, and a heavy subject (S2) moved the repository into the subject. An inline link in advisory 53's status table drew a render warning (a 64-character unbreakable run in a table cell) and is now a reference link.
- counts.py on the final tree: every subsection heading of UPSTREAM-STATUS.md matches its bullets, every priority heading matches the sum of its subsections, and the states add up to 104 (13, 4, 19, 15, 50 and 3).
- Push gate `verification/maintainer-triage/check_index.py`: "PASS: 89 linked issues (including log-only #9084), 7737 local review links present, GUI fix coverage truthful". `pytest -q test_index.py`: 14 passed.
- Each review quote appears byte for byte on the pages that carry it, and it is the whole inline comment.
- The added lines name no lab host, IP address, instance ID, or internal lane or item name.
- Renders: full pages before and after, and close-ups of every changed spot after the last edit. I looked at the README entry (desktop light and dark, phone dark) and the README row (desktop light, phone light). On the upstream-status page: the count table, the Arch row and the moved row (desktop light, phone light). Also WORKAROUNDS.md §20 (desktop light, phone dark), the folder 02 row (desktop light), advisory 53's status table (phone light) and its upstream paragraph (desktop dark), and both qubes-doc proof pages (desktop light, phone light). Everything reads well at both widths.
- docs.patch equals `git diff` of the clone and the round-3 input (`cmp`), sha256 `b99f5ff8749cfcfc6c788fe7bf1a49b6ba6c1f54ec476f3d9c0fdff403d4b67b`. Copied to the lab lane dir, it has the same sha256, and `git apply --check` passes on the lab tracker's HEAD `d37f2ebe5` at 22:11 UTC.
- The clone `/srv/lanes/DOCS-REFRESH-20261219-2128/tracker` on aws2 was deleted after these checks.
- The comment checker flagged `crop.py`, the close-up tool copied from the previous refresh. Its only flagged line is the shebang, which selects the render venv's Python, so it stays. The script is not part of docs.patch.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, docs.patch, with PLAN.md, NOTES.md and three close-ups as context | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 5 of 14 cuts taken, one in part: "so even new installs need the re-key steps", the shorter doc-site sentence, the repeated "`#11350` is still open." dropped, and two small trims. 9 rejected: 5 rewrote older text, the rest dropped the workaround note, broke the section's tense or brought back a style-check finding. Two reader points taken: the #1787 row now says why no release is needed, and advisory 53's "Shown by" row now names the bare-metal run of 12 December instead of "Not under Qubes." |
| 2 | prose, docs.patch, with the round-1 answers | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 0 of 10 cuts taken: none corrected a fact, and one would have brought back the identifier-density warning. Two reader points taken: the README row said "no template built with it yet", which our own #83 record contradicts, and now says "not yet in a published template". The README now tells readers who copied the old recipe to replace `*` with the port, as the one-port record shows working |
| 3 | prose, docs.patch, with the round-2 answers | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 0 of 4 cuts applied: this is the last round, and docs.patch is its input byte for byte (`cmp`). Two cuts reworded the new sentences and two rewrote older text. None corrects a fact |

Round 1 also served as the plan review, with PLAN.md as its context, as in the previous refreshes. `git diff --shortstat`: 7 files changed, 23 insertions(+), 19 deletions(-) before round 1, and 25 insertions(+), 20 deletions(-) after it. The growth is the corrected "Shown by" row and its one link definition, and it stayed there through rounds 2 and 3. The rounds and every RESPONSES.md are in `/srv/lanes/council/DOCS-REFRESH-20261219-2128/round-N/` on aws2 and in `COUNCIL/DOCS-REFRESH-20261219-2128/round-N/` on the lab host.

The disclosure lines stay accurate. The upstream-status page says "Claude Opus 5.5 wrote this page and ran its checks, ... and GPT 6.3 Astra reviewed each". The README credits "edits by Claude Opus 5.5" and "Review by GPT 6.3 Astra". The folder 02 index says "text of this index by Claude Opus 5.5", and WORKAROUNDS.md names "revisions by Claude Opus 5.5" and "review by GPT 6.3 Astra". Advisory 53 now adds "GPT 6.3 Astra reviewed the 19 December fix state." The two qubes-doc proof pages say "page text by Claude Opus 5.5, text review by GPT 6.3 Astra".

## Duplicates

This is a tracker docs edit, not a PR, issue, comment or mail, so no judge-queue item was created. The previous refresh is published (`3a7423e70`), and no other docs lane ran since then.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, all seven page edits, PLAN.md, NOTES.md, the RESPONSES.md of each round and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`). It is the PI_MODEL of the session, and every assistant message of the transcript ran on it (72 of 72 at 22:11 UTC). The writer gate moved the lane from Fable 5.2 to Opus 5.5 at start (family.note, 21:28:12Z). No refusal fallback answered any turn |
| Council critic (cut and reader), rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Style, render, count, gate and apply checks | style-check, render_md.py, counts.py, check_index.py and git; no model |
