# DOCS-REFRESH-20261219-1525: summary

The tracker's user-facing pages now show the state of 19 December 2026 at about 16:00 UTC. `docs.patch` changes 4 files against the published tracker `main` `ec3f994fa` (BASE.txt). One thing changed what the pages say: hughsie, a fwupd maintainer, commented on our fix fwupd/fwupd#11617 at 15:23:37 UTC. Three pages still said the pull request had no review. The upstream-status page now lists the finding under "Low: fix under review", the folder 04 index and advisory 08 give the new fix state, and the README's 19 December entry has a paragraph on it. Nothing was pushed, posted or mailed.

## Owed to maintainers (do these first)

Both need a lane of their own with `"priority": "maintainer"`. This docs lane wrote no reply.

1. **fwupd/fwupd#11617** (`sec:low`, open). hughsie, 19 December 15:23:37 UTC: "I am getting a bit frustrated by the amount of code the qubes support requires. Now that jcat is handled inside fwupd, we shouldn't really be requiring to use `jcat-tool verify`". Our pull request keeps the `jcat-tool verify` step and adds an `openssl cms` check: +64 and -1 lines in `contrib/qubes/src/fwupd_receive_updates.py`, +116 test lines, and a new `Requires: openssl >= 1:3.2` in the spec. Context for the answering lane: advisory 08 says the fwupd daemon checks the metadata again on `refresh`, while `update-heads` has no second check.
2. **QubesOS/qubes-core-admin#1047** (draft, `perf:low`). ben-grande, 19 December 13:44:11 UTC, answering our question "Should this PR still close #9902?": "If you try with less HVMs and more PVHs (still up to 30 running qubes), does the time to do some operations drastically change (depending on `vir_mode` validation)?" He also asks which method measured the 3.2 s `qvm-ls`: sequential calls, or `qvm-ls` in another shell before the attachment finishes ("The second method is preferred to benchmark the slow down"). And: "You may also consider your other open PRs related to performance and see if they help here." No user-facing page tracks #1047.

## Publish

- The docs loop publishes this lane with `docs_publish.py`, as it did for the previous refresh. The base is the lab checkout's HEAD and its `origin/main`, `ec3f994fa` (14:49:25 UTC, a mirror of one `work/` path). The checkout's local `main` branch (`bbe1f1c0d`) is stale and was not used. At 16:05 UTC the lab HEAD was still the base, and `git apply --check` passes there.
- The push gate `verification/maintainer-triage/check_index.py` passes with the patch applied: "PASS: 89 linked issues (including log-only #9084), 7737 local review links present, GUI fix coverage truthful". `pytest -q test_index.py`: 14 passed.
- No proof folder needs publishing: no proof folder was added in this window.

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt, byte for byte the input of the last council round (sha256 `52e824e37b0a7956bc7c54c504ac27f4344c1f87242fd69265a9116367c36606`) |
| `BASE.txt`, `FILES.txt` | The base commit and the 4 changed files |
| `PLAN.md` | The problem, options A to D, the category decision and the choice with its evidence |
| `NOTES.md` | The source and check time of every new fact, the last look before delivery, and the checks |
| `renders/<file>/before/`, `renders/<file>/after/` | For each changed file: `desktop-light.png` and `phone-light.png` before and after, and `desktop-dark.png` after (full pages at 1280 and 390 px, capped at 16000 px) |
| `renders/changed-spots/` | Close-ups of the five changed spots, before and after, in light and dark at desktop and phone width (40 images) |
| `snapscan.py`, `community_rows.py`, `precedents.py`, `other_urls.py`, `pkg.sh`, `counts.py`, `crop.py`, `spots.json` | The read-only scripts behind the checks, and the close-up tool |
| `council-round1.log` to `council-round3.log` | The council runs; the rounds and their answers are in `COUNCIL/DOCS-REFRESH-20261219-1525/round-N/` |

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | The 19 December entry gains a paragraph: "Our fix [fwupd/fwupd#11617][pr-fwupd-11617] makes the Qubes tools in upstream fwupd require signed firmware metadata. hughsie, a fwupd maintainer, replied:" followed by his comment, quoted in full | hughsie's comment (anonymous API, about 15:30 and again at 16:02 UTC, not edited); fwupd's MAINTAINERS file lists "Richard Hughes <email>" |
| advisories/UPSTREAM-STATUS.md | The fwupd row moves from "Low: no reaction yet" to "Low: fix under review", with "On 19 December, hughsie, a fwupd maintainer, wrote on our fix:", the quote and "It is not merged yet." Counts: fix under review 18 to 19, no reaction yet 52 to 51; the Low subsections 3 to 4 and 29 to 28; the total stays 104. Opening: "GitHub was checked again at 20:30 UTC and on 19 December at 02:52, 09:13 and 15:30 UTC." | the same comment; the page's state definitions and its own rows (see Category); the GitHub checks of 15:28 to 15:35 UTC in NOTES.md |
| advisories/04-community-projects/README.md | The fwupd cell: "Fix sent as [fwupd#11617][fwupd-11617] on 17 December 2026. A maintainer replied." (was "Fix sent as [fwupd/fwupd#11617][fwupd-11617] on 17 December 2026, no review yet."). The link label follows the table's `repo#N` style, which keeps the row at 400 characters. The last line: "The fix states were checked on 18 December 2026, and those on GitHub again on 19 December." | the same comment; the six other GitHub rows still have no reply from anyone but us (snapshot of 13:27 UTC, search of 15:29 UTC); the mail and private-report rows keep the 18 December check |
| advisories/04-community-projects/08-LOW-fwupd-contrib-qubes-update-heads-unsigned-metadata.md | Fix state: "It had no review on 18 December 2026." becomes "On 19 December 2026, hughsie, a fwupd maintainer, wrote on the pull request:", the quote and "It is still open." The model line adds "review of the 19 December fix state by GPT 6.3 Astra" | the same comment; the council rounds |

## Category

The first choice was "Low: maintainer reaction, no fix", by analogy with qubes-issues#6768. The round-1 reader asked whether a maintainer questioning the implementation on an open fix pull request counts as reviewing it. The page's own rows say it does. omeg proposed a different approach on our open qubes-core-agent-windows#21 (10 and 14 December), and DemiMarie only commented on our open qubes-gui-daemon#198 (14 December). Both rows are under "Medium: fix under review" (checked in the snapshot with `precedents.py`). The rows under "maintainer reaction, no fix" are declines, a closed pull request, answers on an issue or a feature request without a fix pull request (#6768), a request for something else first (#1013), private acknowledgments and #11422. hughsie answered on our open fix and didn't decline it, so the row is under "Low: fix under review". PLAN.md records the change.

## Not changed, with the reason

- ben-grande's questions on #1047 and his `openQArun` comment on his own draft qubes-core-admin#921 (15:12 UTC; codecov[bot] edited its comment there at 15:51 UTC): no user-facing page links either pull request.
- An automated review by <email> answered the igb RFC patch 1/2 on 18 December at 14:41:50 UTC. It points out the missing Signed-off-by, which the RFC explains. It is not a maintainer answer and came before this window. The upstream-status sentence "No reply to the RFC patch series mailed on 17 December." dates from the page's mail check of 18 December 05:57 UTC, before that message.
- The two Xen-wave setup lanes (XEN-WAVE-SETUP-20261219 and its review) built tooling for a later review wave and reported no finding.
- Packages, bulletins and XSAs: unchanged (NOTES.md). R4.3 dom0 `current` still has Xen 4.19.6-7 and `qubes-gui-daemon` 4.3.20, and no QSB-129 kernel; qubes-secpack `main` is `32b11ee0` (QSB-132), and the newest XSA is XSA-552. README section 1a and its 19 December statement stay correct.
- The proof READMEs and the audit notes mention #11617 only in dated sentences that are still true ("which is open on 18 Dec", "fix sent as ... on 17 December 2026"). The PKCS#7 proof page has no status line.
- docs/submissions.md is generated. It still says "List as of 2026-12-19 09:19 UTC" and will show the new last-activity times when it next runs.

## What I couldn't verify

- Mail and private reports after the upstream-status page's mail check of 18 December 05:57 UTC: this lane can't read the audit's inbox. Of the public archives, only lore.kernel.org was searched (one message, the bot review above); the win-pv-devel, freedesktop and coreboot archives were not. The page keeps that time for mail.
- Activity after the last look at 16:01 UTC.

## Follow-ups

1. When fwupd/fwupd#11617 moves on (a revision, a review, a merge or a close), the upstream-status row, the folder 04 cell and the fix state of advisory 08 need the next state.
2. The next full mail check of the upstream-status page should account for the bot review of the igb RFC (18 December 14:41:50 UTC). It isn't a maintainer answer, so the state stays "no reaction yet".
3. Base findings kept, outside this edit: the README's 4 style warnings and 12 render warnings, the upstream-status page's 1 style warning and the folder 04 index's 1 style warning (S6 on its "Models used" sentence). They are unchanged from the base.

## Checks

| File | style-check, base to after (failures/warnings) | render `--check`, base to after (errors/warnings) |
|---|---|---|
| README.md | 0/4 to 0/4 | 0/12 to 0/12 |
| advisories/UPSTREAM-STATUS.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/04-community-projects/README.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/04-community-projects/08-LOW-fwupd-contrib-qubes-update-heads-unsigned-metadata.md | 0/0 to 0/0 | 0/0 to 0/0 |

- style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Compared finding by finding with line numbers ignored, no file gains or loses a finding. Every remaining WARN is in older text: the README's 4, the upstream-status page's 1 and the folder 04 index's "Models used" sentence.
- The first wording of the folder 04 cell made its row 531 characters long, which drew a render WARN (over 400). The final cell keeps the row at 400 characters, the same as the table's first row, and the WARN is gone.
- counts.py on the final tree: every subsection heading of UPSTREAM-STATUS.md matches its bullets, every priority heading matches its subsections, and the states add up to 104 (12, 4, 19, 15, 51 and 3).
- The quote appears byte for byte on the three pages that carry it, and it is the whole comment.
- Renders: full pages before and after, and close-ups of every changed spot after the last edit. I looked at the README entry (desktop light and dark, phone dark), the count table (desktop light), the "Low: fix under review" list (desktop light, phone dark), the folder 04 row (desktop light, phone light) and advisory 08's fix state (phone light). Everything reads well at both widths.
- The added lines name no lab host, IP address, instance ID, or internal lane or item name.
- docs.patch equals `git diff` of the clone and the round-3 input (`cmp`). Copied to the lab lane dir, it has the same sha256, and `git apply --check` passes on the lab tracker's HEAD `ec3f994fa` at 16:05 UTC.
- The clone `/srv/lanes/DOCS-REFRESH-20261219-1525/tracker` on aws2 was deleted after these checks.
- The comment checker flagged `crop.py`, the close-up tool copied from the previous refresh. Its only flagged line is the shebang, which selects the render venv's Python, so it stays. The script is not part of docs.patch.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, docs.patch, with PLAN.md, NOTES.md and two close-ups as context | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 4 of 8 cuts taken in part or adapted: one introduction for the README quote, the date first in the upstream-status row, a comma after the date in advisory 08, one "2026" fewer in the folder 04 check line. The role stays an appositive after the name, as elsewhere in the tracker. 4 rejected: they rewrote older text outside this update. The reader's question on the category was taken: the row moved to "Low: fix under review", following the page's own precedents |
| 2 | prose, docs.patch, with the round-1 answers | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 2 of 2 cuts taken ("require signed firmware metadata", "replied") |
| 3 | prose, docs.patch, with the round-2 answers | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 0 of 4 cuts applied: this is the last round, and docs.patch is its input byte for byte (`cmp`). Three cuts repeat round 1's rejected "fwupd maintainer hughsie" title form, and one the label-and-colon date line. None corrects a fact |

Round 1 also served as the plan review, with PLAN.md as its context, as in the previous refreshes. `git diff --shortstat` stayed at 4 files changed, 12 insertions(+), 10 deletions(-) through all three rounds. The rounds and every RESPONSES.md are in `/srv/lanes/council/DOCS-REFRESH-20261219-1525/round-N/` on aws2 and in `COUNCIL/DOCS-REFRESH-20261219-1525/round-N/` on the lab host. The disclosure lines stay accurate: the upstream-status page says "Claude Opus 5.5 wrote this page and ran its checks, ... and GPT 6.3 Astra reviewed each". The README credits "edits by Claude Opus 5.5" and "Review by GPT 6.3 Astra". The folder 04 index names Claude Opus 5.5 among the writers and GPT 6.3 Astra among the reviewers. Advisory 08 now names GPT 6.3 Astra for the review of its fix state.

## Duplicates

This is a tracker docs edit, not a PR, issue, comment or mail, so no judge-queue item was created. The previous refresh is published (`0083142f8`), and no other docs lane has run since then.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, all four page edits, PLAN.md, NOTES.md, the RESPONSES.md of each round and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`). It is the PI_MODEL of the session, and every assistant message of the transcript ran on it (77 of 77 at 16:06 UTC). The writer gate moved the lane from Fable 5.2 to Opus 5.5 at start (family.note, 15:25:14Z). No refusal fallback answered any turn |
| Council critic (cut and reader), rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Style, render, count, gate and apply checks | style-check, render_md.py, counts.py, check_index.py and git; no model |
