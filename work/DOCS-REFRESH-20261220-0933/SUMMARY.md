# DOCS-REFRESH-20261220-0933: summary

Two things changed after the last refresh (20 December 2026, 03:31 UTC), and they left five user-facing pages of the tracker incomplete. `docs.patch` updates those five pages against the lab tracker's `main` `74b366cb8` (BASE.txt). At 06:32 UTC Zrubi force-pushed a reworked QubesOS/qubes-core-admin#1013, the open pull request behind advisory 67. Zrubi wrote that our paranoid-restore point is "Not addressed in this update". At 08:24 UTC Kicksecure merged into sdwdate `master` its own fix for the sdwdate finding of advisory 34, which this audit never reported and no sdwdate release carries yet. Nothing was pushed, posted or mailed.

## Owed to maintainers (do these first)

The same three as at the previous refresh. Each needs a lane of its own with `"priority": "maintainer"`. The snapshot of 09:44:44 UTC shows no update on any of them after 19 December, so none has an answer from us yet.

1. **QubesOS/qubes-core-agent-linux#712** (`sec:high`, open). marmarek requested changes on 19 December at 18:06:31 UTC: "Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?"
2. **fwupd/fwupd#11617** (`sec:low`, open). hughsie, 19 December 15:23:37 UTC, on the amount of Qubes code and the `jcat-tool verify` step.
3. **QubesOS/qubes-core-admin#1047** (draft, `perf:low`). ben-grande's questions of 19 December 13:44:11 UTC on the benchmark method.

For triage, not owed as far as I can tell: Zrubi's rework comment on #1013 (06:32:44 UTC) mentions the account under point 4. Zrubi wrote the pull request and isn't a maintainer, and the comment asks us nothing ("If the maintainers tell me what they want here, I will add it."). The orchestrator decides.

## Publish

- The docs loop publishes this lane with `docs_publish.py`. The base is the lab checkout's HEAD and its `origin/main` at the start, `74b366cb8` (09:24:08 UTC, a mirror of two `work/` paths). At 10:20:47 UTC the lab HEAD was `eeaf20ec6` (another `work/` mirror), and `git apply --check` of the copied `docs.patch` passes there.
- The push gate `verification/maintainer-triage/check_index.py` passes with the patch applied: "PASS: 89 linked issues (including log-only #9084), 7737 local review links present, GUI fix coverage truthful". `pytest -q test_index.py`: 14 passed.
- No proof folder needs publishing: no proof folder was added in this window, and this lane wrote none.
- `docs.patch`: 5 files changed, 25 insertions, 14 deletions, sha256 `10092ec052363f7997fc0ea7618f6d090c89db4ce79186cf9d347616c4772207` on both hosts. It equals round 2's input byte for byte (`cmp`).

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt, byte for byte the input of the last council round |
| `BASE.txt`, `FILES.txt` | The base commit and the 5 changed files |
| `PLAN.md` | The problem, options A to D, the trade-offs and the choice (B) with its evidence |
| `NOTES.md` | The source and check time of every fact, and the pages read for staleness |
| `renders/<page>/before/`, `renders/<page>/after/` | For each changed page: `desktop-light.png` and `phone-light.png` before and after, and `desktop-dark.png` after (full pages at 1280 and 390 px, capped at 16000 px) |
| `renders/changed-spots/` | Close-ups of the ten changed spots, before (desktop and phone, light) and after (desktop and phone, light and dark) |
| `base-checks/`, `after-checks/` | style-check and render `--check` output of each page, before and after |
| `crop.py`, `spots*.json`, `work/dates.py`, `work/pkg.sh` | The close-up tool (copied from the refresh of 19 December 21:28 UTC) and its spot lists, and the read-only package and upload-date checks (copied from the previous refresh with a new cut-off) |
| `council-round1.log`, `council-round2.log`, `docs.round1.patch`, `docs.round2.patch` | The council runs and their inputs; the rounds and their answers are in `COUNCIL/DOCS-REFRESH-20261220-0933/round-N/` |

## What changed

| Page | Change | Source |
|---|---|---|
| advisories/02-outside-threat-model-worth-fixing/67-LOW-qubes-core-admin-1013-sriov-pool-from-paranoid-restore.md | Status table: "Shown" adds "Both tested the pull request at commit b4f3f4ce."; "Not shown" adds "The pull request as reworked on 20 December."; "Fix" adds "Zrubi, who wrote the pull request, reworked it on 20 December and wrote that this point is "Not addressed in this update"." The Fix section gets a paragraph between ben-grande's reply and the list of places for a rule: the rework (no core code, still disposables only), Zrubi's two sentences on this point, "Zrubi will add a rule if the maintainers choose one." and "This audit hasn't tested the reworked code." New link definition `[rework]` | #1013 comment 7881945837 (06:32:44 UTC) and the patch of head `2a475361`; proof README (tested head `b4f3f4ce`) |
| advisories/UPSTREAM-STATUS.md | Opening: "and on 20 December at 09:53 UTC" added to the GitHub check times. The #1013 row: the finding now says the feature is one "that an open pull request adds", and the status adds "On 20 December Zrubi, who wrote the pull request, reworked it and wrote that this point is "Not addressed in this update"." in place of "No fix yet.". The row stays under "Low: maintainer reaction, no fix", so no count changes | the same #1013 sources; GitHub search at 09:53:28 UTC |
| proofs/QubesOS__qubes-core-admin__1013__functional-defects/README.md | Opening adds "On 20 December 2026 the author force-pushed commit 2a475361. None of these tests ran on the rework." The bullet on the announced move now reads "The author moved the assignment to the `domain-create-on-disk` event on 20 December 2026, as announced.", "expects" becomes "expected", and it adds "The author writes that the reworked handler acts only on disposables with `auto_cleanup`, so it doesn't change named disposables." | the same #1013 sources (comment: "The handler only acts on disposables with `auto_cleanup`"; PR body: "Named disposables are not changed.") |
| advisories/02-outside-threat-model-worth-fixing/34-MEDIUM-whonix-onion-grater-bisq-sdwdate-and-qubes-whonix.md | Status date 18 to 20 December 2026. Upstream row: the onion-grater check date 17 to 20 December, and "Kicksecure fixed the sdwdate finding on its own in `master` on 20 December 2026. No release has the fix yet." The Upstream section gets a paragraph: "Kicksecure fixed the sdwdate finding on its own. Since 20 December 2026, the helper on `master` reads only the response headers and doesn't follow redirects, as in this audit's patch ([code])." and "No sdwdate release has the fix yet: the newest tag, `29.7-1`, doesn't contain it."; "No upstream issue or pull request covers the other findings." becomes its own paragraph. New link definition `[sdw-master]`, a permalink to lines 119 to 124 of `url_to_unixtime` at `631d765a8027` | Kicksecure/sdwdate `master` `631d765a8027` (merge of 08:24:34 UTC), `b451817`; `git ls-remote --tags`; snapshot files of onion-grater#15 and #16 |
| patches/verified/frontiers/README.md | Opening: "The Heads fix is merged upstream, and Kicksecure fixed the sdwdate bug on its own in `master` on 20 December 2026. That day several other issues and pull requests were still open, ..." (was "On 18 December 2026 several ..."). The table's lead-in says "State on 20 December 2026". The row "sdwdate, qubes-whonix: Not reported" is split: "sdwdate: Not reported. Kicksecure merged its own fix into `master` on 20 December 2026. No release has it yet." and "qubes-whonix: Not reported" | the sdwdate sources; every other row rechecked in the snapshot of 09:44:44 UTC and, for qubes-issues#11360, the GitHub API (NOTES.md) |

## Not changed, with the reason

- README.md: rank row 67 names the open pull request and says that released Qubes OS is not affected, which still holds. The Whonix row describes this audit's patch. Like its `anon-gw-anonymizer-config` `3:22.1-1` note, it would name an upstream fix once a release has it, and no sdwdate release has one yet. "Issue and PR status checked 19 December 2026" is still true as written.
- advisories/02-outside-threat-model-worth-fixing/README.md, rows 67 and 34: still true, for the same reasons.
- proofs/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/README.md: its first paragraph names the tested commit, `b4f3f4ce`, and advisory 67 carries the status.
- docs/audits/exp-u41-2026-12-14.md and docs/coverage-status-2026-12-18.md: dated records, left as written (the previous refreshes' precedent).
- advisories/WORKAROUNDS.md: it has no section for #1013 or sdwdate.
- docs/submissions.md is generated and lists only our own items, so neither event shows there.

## What I couldn't verify

- Whether the reworked #1013 (`2a475361`) still gives disposables of a restored template a VF. The pages say only what Zrubi wrote and that this audit hasn't tested the rework.
- Who ran the "Codex Security" check behind sdwdate's fix. The commit names the bot account `assisted-by-ai`, so the pages say only that Kicksecure fixed it "on its own".
- Mailing-list archives and mail: lore.kernel.org answered both hosts with a bot check, and this lane can't read the audit's inbox. The upstream-status page keeps its mail and list check time of 18 December 05:57 UTC.

## Follow-ups

1. **#1013 review.** docs/coverage-status-2026-12-18.md says "We will review new code when it lands: [...] the SR-IOV redesign in QubesOS/qubes-core-admin#1013". Whether the rework of 20 December is that redesign is the orchestrator's call. A run of the advisory 67 checks on `2a475361` would let its "Not shown" row and the defects record drop their caveats.
2. **sdwdate release.** When a tagged sdwdate release (newer than `29.7-1`) contains `b451817`, advisory 34 and the frontiers row should say the fix is released. The README's Whonix row and folder 02 row 34 can then name it the way they name the `anon-verify` fix.
3. **Carried from the previous refresh, unchanged in this window:** advisory 53's lead paragraph names only the container run; folder 02 row 1 doesn't name the bare-metal run or the plain-KVM environment; the Wyng row counts only tags as releases (an editorial call). Each is older than both refreshes and was left alone, as the brief asks for pages nothing changed for. The events still awaited: a template built with QubesOS/qubes-builder-archlinux#83 published (the newest is still `4.3.0-202608190001`), the next state of #712, confirmation of besendorf's note on QubesOS/qubes-issues#11425 (Arch's xorg-server is still 26.1.0-4), fwupd/fwupd#11617 moving on, and `625da9654a88` dropped from `qubes-dev` (the branch hasn't moved).

## Checks

| File | style-check, base to after (failures/warnings) | render `--check`, base to after (errors/warnings) |
|---|---|---|
| advisories/02-outside-threat-model-worth-fixing/67-LOW-...md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/UPSTREAM-STATUS.md | 0/1 to 0/1 | 0/0 to 0/0 |
| proofs/QubesOS__qubes-core-admin__1013__functional-defects/README.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/02-outside-threat-model-worth-fixing/34-MEDIUM-...md | 0/20 to 0/20 | 0/0 to 0/0 |
| patches/verified/frontiers/README.md | 0/9 to 0/9 | 0/5 to 0/5 |

- style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Compared finding by finding with line numbers ignored, no file gains or loses a warning. The added findings are low-level notes only. "is created" and "is read" (S3) are inside Zrubi's quoted sentence on advisory 67, and 'is "Not addressed' (S3) is in the quote on the upstream-status page. Quotes stay verbatim. "has the fix" (W3) on advisory 34 is the plain idiom.
- Warnings my first draft added, and what fixed them: a long sentence (S6) in advisory 67's new paragraph, now one sentence before a two-sentence quote; a possessive chain (W12) in advisory 34's new paragraph, now "the helper on `master` reads only the response headers"; and an agentless passive (S3, low) in the defects record, now "so it doesn't change named disposables".
- Each quote of Zrubi appears byte for byte in comment 7881945837. The sdwdate permalink (lines 119 to 124 at `631d765a8027`) shows `requests.get(` with `stream=True,` and `allow_redirects=False,`. Both new links answered 200.
- The added lines name no lab host, IP address, instance ID, or internal lane or item name.
- Renders: full pages before and after, and close-ups of all ten changed spots after the last edit. I looked at every changed spot at desktop width in light mode, at advisory 67's Fix section in dark mode, and at phone width at advisory 67's Fix section, advisory 34's status table (dark), the upstream-status row (dark), the frontiers row and the defects record's opening. Nothing scrolls sideways, and everything reads well at both widths. In the frontiers table "qubes-whonix" now breaks at its hyphen in the narrow first column, as the table's two-word names already wrap there.
- The comment checker flagged `crop.py`, the close-up tool copied from the refresh of 19 December 21:28 UTC. Its only flagged line is the shebang, which selects the render venv's Python, so it stays. The script is not part of docs.patch.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, `docs.round1.patch` (24 insertions, 13 deletions), with PLAN.md, NOTES.md and three close-ups as context | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 7 of 16 cuts taken, 3 of them in part: the status-row split, "On this point Zrubi wrote:", "Zrubi will add a rule if the maintainers choose one.", "No fix yet." deleted (the new sentence carries the state), "for the same bug" dropped, the defects record's two short sentences, and "moved ... as announced". 9 rejected: 3 rewrote older text, and 6 dropped which code was tested, Zrubi's role, the word "yet", or wording kept in step across pages. Two reader points taken: the frontiers table now says "State on 20 December 2026" after every row was rechecked, and the upstream-status row says the feature is one "that an open pull request adds" |
| 2 | prose, `docs.round2.patch` (25 insertions, 14 deletions), with PLAN.md, NOTES.md, the round-1 answers and three close-ups | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 0 of 5 cuts taken: none corrected a fact, one brought back the passive style-check had flagged, and two would break wording kept in step across pages. Two reader questions answered without a change: the bullet claims nothing about the `KeyError`, and the row already gives the current state in Zrubi's words |

The council ended after round 2: it was clean, and no edit followed it. The diff grew by one changed line between the rounds, the frontiers table's lead-in, from round 1's reader answer. The answers are in `COUNCIL/DOCS-REFRESH-20261220-0933/round-N/RESPONSES.md` on the lab host. council.py runs each critic with `--no-model-fallback` and accepts an answer only when the models of its transcript match the assigned one, so GPT 6.3 Astra answered all four runs.

## Duplicates

This is a tracker docs refresh, not a PR, issue, comment or mail, so no judge-queue item was created. No other docs lane ran after the previous refresh.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, PLAN.md, the page edits, NOTES.md and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), the PI_MODEL of the session. Every assistant message of the transcript ran on it (73 of 73 at 10:22 UTC), and no refusal fallback answered any turn. The writer gate moved the lane from Fable 5.2 to Opus 5.5 at start (family.note, 09:33:27Z) |
| Council rounds 1 and 2, cut and reader | GPT 6.3 Astra (`openai/gpt-6.3-astra`), chosen by council.py from outside the author's family. No refusal and no fallback model in either round |
| Checks | git, curl, style-check, render_md.py, crop.py, check_index.py and pytest; no model |
