# DOCS-REFRESH-20261220-1536: summary

One thing changed after the last refresh (20 December 2026, 09:33 UTC), and it left five user-facing pages of the tracker out of date. At 14:32 UTC marmarek requested changes on our pull request QubesOS/qubes-core-qrexec#263 (`sec:mid`), the fix for the RemoteVM routing bug of advisory 20. It is the first maintainer reaction on that pull request. `docs.patch` updates the five pages against the lab tracker's `main` `6104d105d` (BASE.txt), and gives the README a "20 December 2026" entry under "Recent changes". Nothing was pushed, posted or mailed.

## Owed to maintainers (do these first)

Four replies are owed, each needing a lane of its own with `"priority": "maintainer"`. No judge-queue file changed after 09:33 UTC, so none has a queued answer. In the snapshot of 15:05:14 UTC each thread's last update is still the maintainer's comment.

1. **QubesOS/qubes-core-qrexec#263** (`sec:mid`, open), new. marmarek submitted a `CHANGES_REQUESTED` review at 20 December 14:32:41 UTC with one inline comment on `qrexec/policy/parser.py` line 849, the one line the fix changes (`service = f"{transport_rpc}+{target_info['name']}+{request.service}"`): "`self.target` as in the non-remote case?" (https://github.com/QubesOS/qubes-core-qrexec/pull/263#discussion_r4993427594).
2. **QubesOS/qubes-core-agent-linux#712** (`sec:high`, open). marmarek requested changes on 19 December at 18:06:31 UTC.
3. **fwupd/fwupd#11617** (`sec:low`, open). hughsie, 19 December 15:23:37 UTC.
4. **QubesOS/qubes-core-admin#1047** (draft, `perf:low`). ben-grande's questions of 19 December 13:44:11 UTC.

For the orchestrator, not owed: forum thread 44428 has one new post, #206 at 14:05:58 UTC. It is by tanky0u, a community member who isn't staff, and replies to the user's post #173: "honestly stop interacting with any of my content, you've been harassing to push your goal posts which I'm wholly uninterested in." It names no finding and changes no page. The agents have no forum credentials and never post there.

## Publish

- The base is the lab checkout's HEAD and its `origin/main` at the start, `6104d105d` (15:29:43 UTC, a `work/` mirror). At 16:20 UTC the lab HEAD was `0e657c8ea`, a `work/` mirror of this lane's round-1 council files, and `git apply --check` of `docs.patch` (as copied to the lab lane dir) passes there.
- The push gate `verification/maintainer-triage/check_index.py` passes with the patch applied: "PASS: 89 linked issues (including log-only #9084), 7737 local review links present, GUI fix coverage truthful". `pytest -q test_index.py`: 14 passed.
- No proof folder needs publishing. None was added in this window, and this lane wrote none.
- `docs.patch`: 5 files changed, 24 insertions, 12 deletions, sha256 `0efa2eaffe3e83e8712232c4865835b1cc897e655234e9ce60ed67d9dc6e8580`. It equals round 3's input byte for byte (`cmp` against a fresh `git diff` and against `docs.round3.patch`).

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt, byte for byte the input of the last council round |
| `BASE.txt`, `FILES.txt` | The base commit and the 5 changed files |
| `PLAN.md` | The problem, options A to E, the trade-offs and the choice (D) |
| `NOTES.md` | The source and check time of every fact, and the pages read for staleness |
| `renders/<page>/before/`, `renders/<page>/after/` | Full pages: `desktop-light.png` and `phone-light.png` before and after, `desktop-dark.png` after, and `manifest.json`. The screenshots stop at 16000 px. The README phone shot and both WORKAROUNDS shots end above the changed spots, so they look the same before and after; the close-ups show those spots |
| `renders/changed-spots/` | Close-ups of the ten changed spots: before (desktop and phone, light) and after (desktop and phone, light and dark). The upstream-status page's new check time is at the top of its full-page render |
| `base-checks/`, `after-checks/` | style-check and render `--check` output of each page, before and after |
| `crop.py`, `spots.json`, `spots-round3.json`, `work/dates.py`, `work/pkg.sh` | The close-up tool (from the refresh of 20 December 09:33 UTC, with an end element added so a spot can span several blocks) and its spot lists, and the read-only package and upload-date checks (copied from that refresh with a new cut-off) |
| `council-round{1,2,3}.log`, `docs.round{1,2,3}.patch`, `shortstat-round{1,2,3}.txt` | The council runs and their inputs. The answers to each round are in `COUNCIL/DOCS-REFRESH-20261220-1536/round-N/RESPONSES.md` on the lab host |

## What changed

| Page | Change | Source |
|---|---|---|
| advisories/UPSTREAM-STATUS.md | The opening's GitHub check times end "and on 20 December at 09:53 and 15:53 UTC". The #263 row moves from "Medium: no reaction yet" to "Medium: fix under review", before the Mirage row, and gains "marmarek requested changes on 20 December. On the changed line, he asked: "`self.target` as in the non-remote case?"". Counts: fix under review 19 to 20, no reaction yet 50 to 49, the two subsections 12 to 13 and 15 to 14. Medium stays 31 and the total 104. All 16 subsection headings match their rows | snapshot file of #263 (review of 14:32:41Z); GitHub search at 15:53:04 UTC; the page's own definition of "Fix under review" ("A maintainer is reviewing or testing a fix"), under which #999 and #712, with changes requested too, are listed |
| advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-qrexec-policy-remotevm-guivm-dispvm.md | Status date 15 to 20 December 2026. The Upstream row reads "The RemoteVM fix [qubes-core-qrexec#263][pr263] is open. marmarek requested changes on 20 December 2026." (was "... is open. It fixes the RemoteVM item."). The fix section gets the paragraph "On 20 December 2026 marmarek requested changes. On the changed line, he asked: "`self.target` as in the non-remote case?" ([review][review263])", with the new link definition `[review263]` for the review comment | the same #263 sources |
| advisories/02-outside-threat-model-worth-fixing/README.md | Row 20: "(open)" becomes "(open, changes requested)". The model line adds "GPT 6.3 Astra reviewed the 20 December fix state.", worded like advisory 53's, because the line named the index's writer and no reviewer | the same #263 sources; README row 207 already writes "(open, changes requested)" for #712 |
| README.md | A new "20 December 2026" entry in "Recent changes", most important first: "marmarek requested changes to our RemoteVM routing fix, [qubes-core-qrexec#263] (`sec:mid`)."; "Kicksecure fixed the sdwdate finding of [advisory 34] on its own in `master`. No sdwdate release has the fix yet."; "Zrubi reworked [qubes-core-admin#1013], the open pull request behind [advisory 67-LOW], and wrote that our point about paranoid restore is "Not addressed in this update"." The section 2 RemoteVM row: "(open)" becomes "(open, changes requested)". New link definition `[pr-qubes-core-admin-1013]` | #263 as above. sdwdate: advisory 34 and the previous refresh's sources; `master` still `631d765a8027` and newest tag still `29.7-1` at 15:47:38 UTC. #1013: advisory 67-LOW and the previous refresh's sources (comment 7881945837); the GitHub search shows no activity on it after 09:30 UTC |
| advisories/WORKAROUNDS.md | Section 25.4, "Permanent fix", adds "marmarek requested changes on 20 December 2026.", as section 20 says it for #712 | the same #263 sources |

The two earlier events of 20 December (06:32 and 08:24 UTC) were already on advisories 34 and 67-LOW, the frontiers patch index and the #1013 defects record, from the previous refresh (tracker commit `e91767162`). That refresh added no README entry for them. The README entry now covers the whole day, because a dated entry with one of three events would read as complete (PLAN.md, option D).

## Not changed, with the reason

- README section 1c row of #263: that table marks only merged or closed states. The 14 December entry is a dated record. Line 13, "Issue and PR status checked 19 December 2026", is still true as written.
- The proof READMEs `QubesOS__qubes-core-qrexec__263`, `QubesOS__qubes-core-qrexec__263-v3`, `QubesOS__qubes-core-qrexec__remotevm-transport-target` and `advisory-20-remotevm-dispvm-live-verdicts`: none claims "no review", and their "open ... on 18 December" lines are dated and still true. The pull request links a pinned permalink of the 263-v3 page (commit `135db2a4`), so an edit there wouldn't reach a reader who follows it.
- proofs/README.md: it names #263 without a state. docs/submissions.md is generated.
- Model lines of README, advisory 20, the upstream-status page and WORKAROUNDS: each already names Claude Opus 5.5 as a writer or editor and GPT 6.3 Astra as a reviewer.

## What I couldn't verify

- Mailing-list archives and the audit's mail, which this lane can't read. The upstream-status page keeps its mail and list check time of 18 December 05:57 UTC.
- What change marmarek expects. The pages quote his question and don't interpret it.

## Follow-ups

1. **The four owed replies** above, #263 first because it is new.
2. **Check-time list.** The upstream-status page's opening lists every GitHub check since 18 December and grows with each refresh. The reader in all three rounds would skip it. A full rewrite of the page could keep only the last full check and the last GitHub check.
3. **Carried from the previous refreshes, unchanged in this window:** advisory 53's lead names only the container run; folder 02 row 1 doesn't name the bare-metal run or the plain-KVM environment; the Wyng row counts only tags as releases. Still awaited: a published template built with QubesOS/qubes-builder-archlinux#83 (the newest is still `4.3.0-202608190001`), an sdwdate release newer than `29.7-1` with Kicksecure's fix, a review of the reworked #1013, Arch's xorg-server moving past 26.1.0-4 for QubesOS/qubes-issues#11425 (still 26.1.0-4, last updated 18 December 01:36:53 UTC), and `625da9654a88` dropped from `qubes-dev` (the branch is still `3d13cb0c61f3`). Wyng is unchanged: newest tag `v0.8.1`, `main` `f1e33ad6eb`.

## Checks

| File | style-check, base to after (failures/warnings) | render `--check`, base to after (errors/warnings) |
|---|---|---|
| advisories/UPSTREAM-STATUS.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/02-outside-threat-model-worth-fixing/20-MEDIUM-OPTIN-...md | 0/9 to 0/9 | 0/0 to 0/0 |
| advisories/02-outside-threat-model-worth-fixing/README.md | 0/0 to 0/0 | 0/12 to 0/12 |
| README.md | 0/4 to 0/4 | 0/12 to 0/12 |
| advisories/WORKAROUNDS.md | 0/2 to 0/2 | 0/8 to 0/8 |

- style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Compared finding by finding with line numbers ignored, no file gains or loses a warning. The README gains two low INFO notes. "has the fix" (W3) is the plain idiom, the same words as advisory 34. 'is "Not addressed' (S3) is a passive inside Zrubi's quoted words, worded as on advisory 67-LOW and the upstream-status page. The quotes stay verbatim.
- The render warnings are all older. One of them grew: folder 02 row 20 was already over the 400-character row limit and went from 570 to 589 characters.
- Each quote appears byte for byte in its source: marmarek's in the snapshot record of the review comment, Zrubi's in advisory 67-LOW (from comment 7881945837).
- The added lines name no lab host, IP address, instance ID, or internal lane or item name (scan of the `+` lines of `docs.patch`).
- Renders: full pages before and after, and close-ups of all ten changed spots after the last edit. I looked at every changed spot at desktop width in light mode, and in dark mode and at phone width at the README entry, the upstream-status row and counts, advisory 20's status table and fix paragraph, the folder 02 row and model line, and WORKAROUNDS 25.4. Nothing scrolls sideways, and the quote renders like the existing #712 quote.
- The comment checker flagged `crop.py`. I removed the provenance comment I had added; the only remaining flagged line is the shebang, which selects the render venv's Python. The script is not part of `docs.patch`.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, `docs.round1.patch` (23 insertions, 11 deletions), with PLAN.md, NOTES.md and three close-ups | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 5 of 8 cuts taken (1, 2, 5, 6, 8). 3 rejected: one broke wording kept in step with advisory 34, one changed "pull request" to "PR" against the entries' prose, one rewrote the upstream-status opening. Reader points taken: "advisory 67" became "advisory 67-LOW", because folder 02 has two reports numbered 67; the quote left the README entry and stays on the two pages that track the fix |
| 2 | prose, `docs.round2.patch` (23 insertions, 11 deletions), with PLAN.md, NOTES.md, the round-1 answers and three close-ups | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 0 of 1 cut taken (a possessive noun subject, and "a release" without saying which). I searched every page for the upstream-status counts after the reader's answer 2: no other page repeats them. The round-1 answers given as context said "22 insertions"; that line is corrected to 23 |
| 3 | prose, `docs.round3.patch` (24 insertions, 12 deletions), with PLAN.md, NOTES.md, the round-2 answers and two close-ups | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | It reviewed the one edit after round 2, the folder 02 model line. 0 of 2 cuts taken (the same "PR" cut as round 1, and a rewrite of older text). The reader's question whether the sdwdate fix belongs on the upstream-status page: no, because that page lists reported security findings and advisory 34 calls the sdwdate item defence in depth, never reported |

The council ended after round 3, the last the skill allows, with no edit after it. council.py runs each critic with `--no-model-fallback` and accepts an answer only when the models of its transcript match the assigned one, so GPT 6.3 Astra answered all six runs.

## Duplicates

This is a tracker docs refresh, not a PR, issue, comment or mail, so no judge-queue item was created. No other docs lane ran after the previous refresh on either host.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, PLAN.md, the page edits, NOTES.md, the council answers and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), the PI_MODEL of the session. All 68 assistant messages of the transcript at 16:20 UTC ran on it, and no refusal fallback answered any turn. The writer gate moved the lane from Fable 5.2 to Opus 5.5 at start (family.note, 15:37:06Z) |
| Council rounds 1 to 3, cut and reader | GPT 6.3 Astra (`openai/gpt-6.3-astra`), chosen by council.py from outside the author's family. No refusal and no fallback model in any round |
| Checks | git, curl, style-check, render_md.py, crop.py, check_index.py and pytest; no model |
