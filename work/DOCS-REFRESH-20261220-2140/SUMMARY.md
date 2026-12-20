# DOCS-REFRESH-20261220-2140: summary

Four things after the last refresh (20 December 2026, 15:36 UTC) left seven user-facing pages of the tracker old or incomplete. `docs.patch` updates them against the lab tracker's `main` `9446a2304` (BASE.txt) and extends the README's "20 December 2026" entry. Nothing was pushed, posted or mailed.

1. **QubesOS/qubes-core-agent-linux#712** (`sec:high`): at 22:07:45 UTC the judge pushed our revision, which drops `--gpgdir` as marmarek's review of 19 December asked, so the fix works on whichever keyring pacman is configured to use. Our reply in his thread followed at 22:20:00 UTC.
2. **QubesOS/qubes-core-qrexec#263** (`sec:mid`): at 21:02:06 UTC we answered marmarek's question ("`self.target` as in the non-remote case?"). The relay finds a RemoteVM only by name, and `self.target` can be a UUID, so the fix stays as it is.
3. **fwupd/fwupd#11617** (`sec:low`): at 20:52:35 UTC hughsie requested changes, with one inline comment on the pull request's `openssl cms -verify` call: "yet another external tool seems kinda crazy". At 21:40:22 UTC we agreed that dom0 shouldn't need OpenSSL or `jcat-tool verify`, and asked whether to remove the experimental `update-heads` command or have it read its release from metadata fwupd already verified.
4. **QubesOS/qubes-gui-agent-linux#282**, the fix for the Arch template updates of our #11425 (`bug:mid`), was merged into `main` by marmarek at 14:48:25 UTC. No earlier refresh caught it, because the pull request isn't ours. R4.3 still has no `qubes-vm-gui` newer than 4.3.21-1, and at 20:56:06 UTC we said so on #11425 with a new proof page.

## Owed to maintainers (do these first)

- **QubesOS/qubes-core-admin#1047** (draft, `perf:low`): ben-grande's questions of 19 December are still unanswered. His comment of 13:44:11 UTC is the last one in the snapshot of 22:11:18 UTC. It needs a lane with `"priority": "maintainer"`.
- The other three replies that the previous summary listed as owed went out in this window: #263 at 21:02 UTC, fwupd/fwupd#11617 at 21:40 UTC, and #712 (revision 22:07 UTC, reply 22:20 UTC). Each now waits for the maintainer: marmarek on #263 and #712, and hughsie's choice on #11617.

For the orchestrator, not owed: besendorf, who wrote #282, commented on #11425 at 20:58:07 UTC: "My PR for qubes-gui-agent-linux was merged to main but not backported to 4.3 yet". It agrees with our comment and needs no reply.

## Publish

- Base: `9446a2304` (22:13:08 UTC), the lab checkout's HEAD and its `origin/main` at 22:16 UTC and again at the final check. `git apply --cached --check` of `docs.patch` passes on it (a temporary index, because a worktree checkout stopped on an LFS smudge). The lane started on `cd8ca16fe`; the three commits after it touch none of the six pages first edited, so their base checks and before renders hold for both heads.
- The push gate passes with the patch applied: `verification/maintainer-triage/check_index.py` prints "PASS: 89 linked issues (including log-only #9084), 7740 local review links present, GUI fix coverage truthful", and `pytest -q test_index.py` reports 14 passed.
- No proof folder needs publishing. The two new ones of this window were published by the judges (`e52da9417` for #11425, `eb3d25de4` for #712), and this lane wrote none.
- `docs.patch`: 7 files changed, 28 insertions(+), 15 deletions(-), sha256 `5fff0cc75802a159e44ce7384f2f117c221ba2df4af8e077b2ad8de261df7098`. Its changed lines are round 3's cut text line for line, and the whole file equals `cut-docs.round3.patch` except for the `index` lines.

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt |
| `BASE.txt`, `FILES.txt` | The base commit and the 7 changed files |
| `PLAN.md` | The problem, options A to D, the trade-offs and the choice (C), with the #712 addition |
| `NOTES.md` | The source and check time of every fact, and the pages read for staleness |
| `renders/<page>/before/`, `renders/<page>/after/` | Full pages: `desktop-light.png` and `phone-light.png` before and after, `desktop-dark.png` after, and `manifest.json`. Screenshots stop at 16000 px, so the WORKAROUNDS shots and the lower parts of the README and upstream-status page don't reach the changed spots; the close-ups show them |
| `renders/changed-spots/` | Close-ups of the 16 changed spots: before (desktop and phone, light) and after (desktop and phone, light and dark) |
| `base-checks/`, `after-checks/` | style-check and render `--check` output of each page, before and after |
| `crop.py`, `spots*.json`, `work/dates.py`, `work/checks-2205.txt` | The close-up tool (from the previous refresh, with this lane's path) and its spot lists, the package-date check, and the raw output of the GitHub, repository and package checks of about 21:50 UTC (the file name's time is wrong) |
| `council-round{1,2,3}.log`, `docs.round{1,2,3}.patch`, `shortstat-*.txt` | The council runs and their inputs. The answers are in `COUNCIL/DOCS-REFRESH-20261220-2140/round-N/RESPONSES.md` on the lab host |

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | The "20 December 2026" entry, most important first: a new first paragraph for the #712 revision ("It now removes the published pacman master key from whichever keyring pacman is configured to use", with the new proof as test record); the #263 paragraph gains "We replied that the fix still passes the name because the relay finds a RemoteVM only by name."; a new paragraph for hughsie's review of #11617 and our answer; a last paragraph: #282 merged into `main`, R4.3 has no newer `qubes-vm-gui`, so the update still fails, and "Use WORKAROUNDS.md §26 until a fixed package reaches those repositories." New link definitions `[proof-712-keyring]` and `[proof-arch-r43]` | the done notes, items and verdicts of the four posts; the snapshots of 21:07:54Z and 22:11:18Z; the #282 API record; the proof pages at `e52da9417` and `eb3d25de4`; the repository listings (NOTES.md) |
| advisories/UPSTREAM-STATUS.md | Opening: "and on 20 December at 09:53, 15:53 and 21:56 UTC". High row (Arch key): "On 20 December we pushed a revision dropping `--gpgdir` so the fix updates whichever keyring pacman uses." Medium #263 row: "We replied that day: the fix keeps the name because the relay requires one and `self.target` can be a UUID." Low #11617 row: the 20 December review with its quote, our agreement and question, and "The fix is not merged yet." No row changes state, so no count changes: all three stay "fix under review", as #999 did with changes requested | the same sources; the search of 21:56:41 UTC for the check time |
| advisories/02-.../20-MEDIUM-OPTIN-...md | Upstream row: "On 20 December 2026 marmarek requested changes and the audit replied." Fix section: a new paragraph with the answer and a `[reply263]` link (`discussion_r4994996191`) | the #263 done note and posted text |
| advisories/02-.../53-HIGH-OPTIN-...md | Status date 19 to 20 December 2026. Fix section: "On 20 December the audit revised `#712` as requested. It now removes the published key from whichever keyring GPGDir in pacman.conf selects", linking the proof. Model line: "GPT 6.3 Astra reviewed the 19 and 20 December fix state." | the #712 done note, verdict and proof page at `eb3d25de4` |
| advisories/04-community-projects/08-LOW-fwupd-...md | Fix state: a new paragraph with the 20 December review, the quote, the audit's agreement and question, a `[reply]` link (`discussion_r4995146637`), and "The pull request is still open." (moved from the paragraph before). Model line: "review of the 19 and 20 December fix state" | the #11617 snapshot record, API reads and done note |
| advisories/04-community-projects/README.md | Row 08: "A maintainer replied." becomes "Changes requested." The check line: GitHub states were checked "again on 20 December". Every GitHub row there was checked that day: six in the snapshot of 21:07:54 UTC, linuxboot/heads#1600 and fwupd/fwupd#11617 by the API | snapshot; API at 21:51:59 UTC |
| advisories/WORKAROUNDS.md | §20 "Permanent fix": "He requested changes to the fix for installed templates that day. The audit revised it on 20 December 2026. It remains open." §26 "Permanent fix": "PR qubes-gui-agent-linux#282 was merged into `main` on 20 December 2026" (was "is open and targets `main`"), and "On 20 December 2026 the newest `qubes-vm-gui` in the R4.3 repositories was 4.3.21-1, and the update still failed ([record])" | #282 API record; archlinux.qubes-os.org listings of `current`, `current-testing` and `security-testing` (22:02:42 UTC); the proof page at `e52da9417` |

## Not changed, with the reason

- WORKAROUNDS §25.4 (#263): no fix is installable yet, and "marmarek requested changes on 20 December 2026" stays true.
- Folder 02 row 20 and the README's section 2 rows of #263 and #712: "open, changes requested" stays true until the maintainer reviews again.
- The README entries of 18 and 19 December and README line 13 ("Issue and PR status checked 19 December 2026"): dated records, still true as written.
- The Arch proof page of 18 December: it claims no state for #282. The four #263 proof pages: their dated lines are still true. The #712 and #11425 proof pages were updated by their own lanes.
- proofs/README.md (the publisher added the new row), docs/submissions.md (generated), docs/audits/exp-u48-2026-12-14.md and docs/pr-999-duplication-root-cause.md (dated records).
- The model lines of the README, advisory 20, the upstream-status page, the folder 04 index and WORKAROUNDS already name Claude Opus 5.5 as a writer and GPT 6.3 Astra as a reviewer.

## What I couldn't verify

- Mailing-list archives and the audit's mail, which this lane can't read. The upstream-status page keeps its mail and list check time of 18 December 05:57 UTC.
- GitHub items that aren't ours after 21:56:41 UTC: a second search at 22:22:06 UTC got a rate-limit error and was not retried. Our open items are covered by the snapshot of 22:11:18 UTC and the judge queue up to 22:24 UTC.
- What the maintainers will decide. The pages quote them and state our answers without guessing.

## Follow-ups

1. **The owed reply on QubesOS/qubes-core-admin#1047** (above).
2. **When a `qubes-vm-gui` newer than 4.3.21-1 reaches the R4.3 repositories:** re-run the #11425 lane's update test and close #11425 if it passes; then WORKAROUNDS §26, the README and the #11425 proof page need an update.
3. **When hughsie answers on fwupd/fwupd#11617:** a rework lane with `"priority": "maintainer"`, and advisory 08 then changes.
4. **Upstream-status page:** its list of GitHub check times grows with each refresh, and the round-3 reader asked for the latest decision first in each row. Both need a rewrite of the whole page, beyond a refresh.
5. **Carried from the previous refreshes:** advisory 53's lead names only the container run; folder 02 row 1 doesn't name the bare-metal run or the plain-KVM environment; the Wyng row counts only tags as releases. Still awaited: a published template built with QubesOS/qubes-builder-archlinux#83 (the newest is still `4.3.0-202608190001`, 22:28 UTC), an sdwdate release newer than `29.7-1` (`master` still `631d765a8027`), and a review of the reworked #1013. Not re-checked here: `625da9654a88` on `qubes-dev`, and Wyng.

## Checks

| File | style-check, base to after (failures/warnings) | render `--check`, base to after (errors/warnings) |
|---|---|---|
| README.md | 0/4 to 0/4 | 0/12 to 0/12 |
| advisories/UPSTREAM-STATUS.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/02-.../20-MEDIUM-OPTIN-...md | 0/9 to 0/9 | 0/0 to 0/0 |
| advisories/02-.../53-HIGH-OPTIN-...md | 0/78 to 0/78 | 0/1 to 0/1 |
| advisories/04-community-projects/08-LOW-fwupd-...md | 0/0 to 0/0 | 0/0 to 0/0 |
| advisories/04-community-projects/README.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/WORKAROUNDS.md | 0/2 to 0/2 | 0/8 to 0/8 |

- style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Compared finding by finding with line numbers ignored, no page gains or loses a warning. Five low INFO notes are new, each read against its rule. W7 "It" appears four times, each with the subject or object of the sentence before as its antecedent: README ("our fix"), advisory 53 (`#712`), advisory 08 ("The audit") and WORKAROUNDS §20 ("the fix"). S3 "was merged" in WORKAROUNDS §26 keeps the pull request as topic, parallel to "Issue ... is open".
- Three warnings that my edits had added were fixed before the council's last round. S6, a long sentence in the README, was split. W11, three identifiers in one WORKAROUNDS sentence, was reworded. The render check flagged the folder 04 row at 425 characters, over the 400-character limit; it was exactly 400 before and is now 397. One low W7 note was fixed too: an ambiguous "It is not merged yet" on the upstream-status page now says "The fix".
- Every quote appears byte for byte in its source. hughsie's "yet another external tool seems kinda crazy" is the body of review comment 4994960056 (snapshot and API). The marmarek quotes are older text.
- The added lines name no lab host, IP address, instance ID, or internal lane or item name (scan of the `+` lines of `docs.patch`).
- Renders: full pages before and after, and close-ups of all 16 changed spots after the last edit. I looked at every changed spot at desktop width in light mode. I also checked dark mode or phone width at the README entry, the three upstream-status rows and the opening, advisory 20's status table and fix section, advisory 53's status table, fix section and model line, advisory 08's fix state, the folder 04 row, and WORKAROUNDS §20 and §26. Nothing scrolls sideways.
- The comment checker flagged `crop.py`. The only flagged line is its shebang, which selects the render venv's Python; the script came unchanged from the previous refresh, apart from the lane path. It is not part of `docs.patch`.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, `docs.round1.patch` (6 files, 20 insertions, 10 deletions), with PLAN.md, NOTES.md and three close-ups | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 11 of 13 cuts taken, one with its date restored. Two were rejected: a five-noun stack (S10), and a rewrite of older text that isn't stale. Every reader question was answered from NOTES.md. Two edits of my own made the wording the same across pages |
| 2 | prose, `docs.round2.patch` (6 files, 20 insertions, 10 deletions), with the round-1 answers and three close-ups | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 5 of 5 cuts taken. Then the #712 revision went out at 22:07 UTC, so its sentences on four pages, advisory 53 among them, went into round 3 |
| 3 | prose, `docs.round3.patch` (7 files, 28 insertions, 15 deletions), with the round-2 answers and three close-ups | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 4 of 4 cuts taken as written; no edit after the round, so `docs.patch` is the round's cut text |

council.py runs each critic with `--no-model-fallback` and accepts an answer only when the models in its transcript match the assigned one, so GPT 6.3 Astra answered all six runs.

## Duplicates

This is a tracker docs refresh, not a PR, issue, comment or mail, so no judge-queue item was created. No other docs lane ran in the window on either host.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, PLAN.md, the page edits, NOTES.md, the council answers and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), the session's PI_MODEL. All 81 assistant messages of the transcript up to 22:33 UTC ran on it, and no refusal fallback answered any turn. The writer gate moved the lane from Fable 5.2 to Opus 5.5 at start (family.note, 21:40:14Z) |
| Council rounds 1 to 3, cut and reader | GPT 6.3 Astra (`openai/gpt-6.3-astra`), chosen by council.py from outside the author's family. No refusal and no fallback model in any round |
| Checks | git, curl, style-check, render_md.py, crop.py, check_index.py and pytest; no model |
