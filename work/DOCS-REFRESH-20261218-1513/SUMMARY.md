# DOCS-REFRESH-20261218-1513: summary

The tracker's user-facing pages now show the state of 18 December 2026, about 15:40 UTC. `docs.patch` changes 9 files against the published tracker `main` `8b1494443` (BASE.txt). It adds the input-diversion audit, the Arch Linux template update failure with its tested workaround (QubesOS/qubes-issues#11425 and a new WORKAROUNDS section 26), and QubesOS/qubes-core-admin#1048, the regression test marmarek asked for on qubes-linux-kernel#1438. It corrects the coverage page, links five proof pages to the pull request or issue they support, and removes internal lane names from 15 rows of the proof index. Nothing was pushed, posted or mailed.

## Publish

- The docs loop publishes this lane with `docs_publish.py`. The base is the lab checkout's HEAD and its `origin/main`, which is the state on GitHub; the checkout's local `main` branch is stale at `bbe1f1c0d` (16 Dec) and is not the base.
- The push gate `verification/maintainer-triage/check_index.py` passes with the patch applied: "PASS: 89 linked issues (including log-only #9084), 7701 local review links present, GUI fix coverage truthful" (88 and 7698 on the base).
- `git apply --check` passes on the lab tracker's newest commit, `3cff468d4` (its HEAD and `origin/main` at 16:04 UTC). The one commit since the base mirrors working data and touches none of the 9 files. Applied there, the push gate passes the same way, and `pytest -q test_index.py` gives 14 passed.
- No proof folder needs publishing: every page the patch links is already in the tracker.

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt, byte for byte the artifact of the last council round |
| `BASE.txt`, `FILES.txt` | Base commit and the 9 changed files |
| `PLAN.md` | The problem, options A to C, and the choice (B) with its evidence |
| `NOTES.md` | The source and check time of every new fact, and the check results |
| `renders/<file>/` | For each changed file: `before-desktop-light.png`, `after-desktop-light.png`, `after-phone-light.png` (full pages, 1280 and 390 px, capped at 16000 px) |
| `renders/changed-spots/` | Close-ups of the README's 18 December entry, WORKAROUNDS section 26 with the contents table, and the changed proof-index rows, in light and dark at desktop and phone width; crops of the coverage page's changed bullet and the integration-test page's opening |

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | 18 December entry: three paragraphs. The input-diversion audit (two `bug:low` findings and no security issue in the two areas a second model family checked; the GUI daemon and Xorg findings unverified, listed without details). The Arch Linux template update failure: #11425, the workaround in WORKAROUNDS section 26, and the test of #282 built for R4.3. #1048 with its result (failed in all five runs on each of 7.3.9-1 and 6.18.66-2, passed in all five with the fix). Seven link definitions. | docs/audits/input-diversion-2026-12-18.md and the verifier lanes' STATUS; #11425 body and its proof; the #1048 proof table; done records |
| advisories/WORKAROUNDS.md | New section 26, "Arch Linux template: updates stop at xorg-server 26.1.0-4": the symptom, an "Am I affected?" check that says it updates the template when you aren't affected, the three-package `IgnorePkg` workaround and why two packages aren't enough, what was and wasn't tested, the warnings that verify it, an Undo step that tells you whether a fixed package has arrived, and the permanent fix (#282 open on `main`, R4.3 needs the backport and a rebuilt package). A contents entry under Templates, and the section in the page's model line. | #11425 body; proof README and logs (verbatim lines from `repro-and-workaround.log`, `fresh-install.log`, `ignorepkg-pacman-syu.log`); Arch repository listings at 15:33 UTC; GitHub API for #282 |
| docs/coverage-status-2026-12-18.md | The input-diversion bullet said "Four tracks started on 18 December, each checked by a second model family". It now links the audit notes, gives the result of the two verified tracks, and says the GUI daemon and Xorg tracks still lack the second check because the providers' safety filters declined or stopped verification. | the audit notes page; the four verifier STATUS files |
| Five proof pages | One sentence each naming the pull request or issue the record supports: domains-sort-key (#1051), entry-points-once (#1050), netvm-loop-walk (#1049), gnttab-deferred-integ-test (#1048), archlinux-xorg-26-abi (#11425). The records were published before their item existed. | the PR and issue bodies in the snapshot, which link these folders |
| proofs/README.md | The "Pull request" column now names #1046, #1048, #1049, #1050, #1051 and #11425 for today's records. 15 rows carried an internal lane name there (DOCS-WORKAROUNDS; FINDINGS-EXP-U32, -U48-A2, -U52-A2, -U58 and -U65; FINDINGS-INPUT-DIV-20261218; EXP-U36); each now names the repository from its folder name, or `none` as its sibling row does. One title lost "(EXP-U36-01 to -06)", another a repeat of #2055, and the "Item 06 (c)" row names its parent checks. A row for the xfwm4 focus-stealing proof, which had none. | folder names; the proof pages; `docs_publish.py` (see Follow-ups) |

## Not changed, with the reason

- No package, bulletin or advisory changed: the R4.3 dom0 `current` repository still had Xen 4.19.6-7 and `qubes-gui-daemon` 4.3.20 and none of the fixed packages (15:26 UTC), qubes-secpack `main` is still `32b11ee0` (QSB-132), and the newest XSA is XSA-552. So README section 1a, SECURITY.md and the "Install the official updates first" part of WORKAROUNDS stay.
- advisories/UPSTREAM-STATUS.md (checked to 05:57 UTC): its rule is that labels and other triage don't count as an answer. From 05:57 to 09:12 UTC the previous refresh found only marmarek's comment on #1438, which isn't a security finding. From 09:12 UTC the snapshot of 15:17 UTC shows, on the page's findings, only the labels on #11423 and #11424. #11425 and #1048 aren't security findings. linuxboot/heads#2295 got only an automated review by `coderabbitai[bot]`, so "no review yet" still holds.
- Advisories 76 and 92: still correct ("Neither the issue nor the pull request had a reply from a maintainer on 18 December" holds; labels aren't replies).
- The performance pull requests #1049 to #1051 and the replies to ben on #1045, #1046 and #1047 stay off the README, as earlier refreshes kept performance work off it; the submissions page lists them.
- The 17 December entry's sentence on #1438 ("marmarek asked for a regression test, and on 18 December he preferred one in the repository") stays: it is true, and the 18 December entry now carries the follow-up.
- The forum Thunderbird-freeze verification asked for changes before anything is published, so nothing of it is public yet.
- Other lanes' reviewed sentences on the five proof pages: three council cuts proposed rewording them, and I left them as their lanes wrote them.

## What I couldn't verify

- Replies to private reports (Xen and SecureDrop security teams): this lane can't read the audit's inbox; the upstream-status page's 05:57 UTC check stands.
- Maintainer activity after the snapshot of 15:17 UTC.

## Owed to maintainers

None new. ben's three reviews of 18 December (#1045 at 10:28, #1046 at 10:14, #1047 at 10:30) were answered by 14:11 UTC, and marmarek's request on #1438, which the previous refresh listed as owed, was answered with #1048 at 11:23 UTC. The snapshot of 15:17 UTC has no later maintainer comment on our items. Not a docs item, but noted for the orchestrator: the backport branch prepared for ben on #1045 stays held for the hang its lane recorded (`REV-1045-BEN-20261218/STATUS`).

## Follow-ups

1. proofs/README.md still has 53 style-check failures and one render error, all present on the base (68 failures there): 47 rows say "nested lab", 2 say "Three-arm", 2 Whonix version strings read as IP addresses, 1 folder name in a link target reads as a lab qube name (folders can't be renamed), the page has no closing disclosure sentence, and the table is 1353 px wide on a 861 px page. That needs a rewrite of the index with its own review.
2. `docs_publish.py` writes the lane name into the first column of every row it adds for a linked proof (`'| {lane} | {title} | see README | ...'` in `publish_linked_proofs()`), which is how 14 of the 15 rows above got one. Deriving `owner/repo` from the folder name would stop it.
3. Proof folders that reach the tracker inside a docs.patch, not through `publish_and_push.py`, get no index row (the xfwm4 proof of the input-diversion write-up).
4. The input-diversion GUI daemon and Xorg findings (two proposed `sec:mid`) still need a check by a second model family.
5. The proof index row "Item 06 (c) of the six Qubes OS behaviour checks" could name the behaviour that item tests (round 3 reader): while one qube floods the `qubes.Log` receiver, journald drops the lines of a slower sender. The row follows the title of its proof page, so the change belongs on that page.
6. Mark DOCS-README-STATUS-20261217 and DOCS-UPSTREAM-STATUS-20261217-1430 as superseded (see Duplicates); the previous refresh asked for that too.

## Checks

- style-check `--kind issue --repo faycalbaklouti/qubes-os-security-lab` on all 9 files: 0 failures on 8 files; proofs/README.md 53 failures, all on the base (Follow-up 1), down from 68. No file has a warning its base didn't have. WORKAROUNDS keeps its 2 base warnings, both outside section 26; the README keeps its 4 (W11 in "The audit in numbers").
- render_md.py `--check`: 0 errors on 8 files; proofs/README.md keeps its one base error (table width). No new warning on any file.
- Push gate: PASS on the base, on the clone and on `3cff468d4` with the patch applied; `pytest -q test_index.py`: 14 passed.
- Renders: full pages before and after for all 9 files, and the close-ups listed above, rendered again from the final tree after the council. I looked at the README entry (desktop and phone, light and dark), WORKAROUNDS section 26 and its contents row (desktop and phone), the index rows, the coverage bullet and the integration-test page, and at the README entry and section 26 again in their final wording. The phone view of section 26 led to naming `breaks dependency` before its code block, because the block scrolls sideways on a phone.
- docs.patch is byte for byte the round-3 artifact (`cmp` with the copy council.py judged) and equals `git diff` of the clone.
- The added lines name no lab host, IP address or instance, and no internal lane or item ID.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, docs.patch, with PLAN.md and the README and WORKAROUNDS close-ups as context | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 18 of 22 cuts taken (7 adapted), 1 replaced by a rewrite, 3 rejected (other lanes' reviewed sentences on the proof pages). The reader's questions led to the untested never-updated case in section 26, an Undo step that tells you whether a fixed package has arrived, and the "Item 06 (c)" row naming its parent checks |
| 2 | prose, docs.patch, with the round-1 answers and PLAN.md | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 4 of 14 cuts taken (1 adapted); the rejected ones would have dropped the audit's own title from a link, the `breaks dependency` cue a phone reader needs, the page's "Proof, from ..." form or the advice to keep the workaround temporary. The Undo step now says "the same dependency errors", which covers both error formats |
| 3 | prose, docs.patch, with the round-2 answers and PLAN.md | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 0 of 4 cuts applied: last round, and docs.patch is its artifact byte for byte (sha256 prefix `790c9d148249b301`) |

Round 1 also served as the plan review, with PLAN.md as its context, as in the previous refresh. `git diff --shortstat` stayed at 9 files changed, 97 insertions(+), 30 deletions(-) through all rounds, because every council edit changed words inside existing lines. The rounds and every RESPONSES.md are in `/srv/lanes/council/DOCS-REFRESH-20261218-1513/round-N/` on aws2 and `COUNCIL/DOCS-REFRESH-20261218-1513/round-N/` on the lab host.

## Duplicates

This is a tracker docs edit, not a PR, issue, comment or mail, so no judge-queue item was created. The previous refresh is published (`db6166707`), and so is FINDINGS-INPUT-DIV-20261218 (`b7edf0d98`). Two finished docs lanes without PUBLISHED.md still touch README.md: DOCS-README-STATUS-20261217 and DOCS-UPSTREAM-STATUS-20261217-1430. The previous refresh carried their still-valid parts and asked for both to be marked superseded (its STATUS and follow-up 5). Neither is in the synced `ops/state/docs.queue` (08:18 UTC) or `findings.queue` (13:50 UTC), so nothing publishes them automatically. They must not be published by hand, because their other hunks conflict with what landed since. No other unpublished docs patch touches the 9 files.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, every page edit, PLAN.md, NOTES.md, RESPONSES.md and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`: all 95 assistant messages of the session file at 16:08 UTC, provider anthropic; the writer gate found Fable unavailable at start, and no refusal fallback answered any turn) |
| Council critic (cut and reader) | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Style, render, gate and apply checks | style-check, render_md.py, check_index.py and git; no model |
