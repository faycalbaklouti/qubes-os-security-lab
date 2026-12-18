# DOCS-REFRESH-20261218-2114: summary

The tracker's user-facing pages now show the state of 18 December 2026, about 21:20 UTC. `docs.patch` changes 5 files against the published tracker `main` `1adebf465` (BASE.txt). It adds the Tor Browser freeze investigation to the README's 18 December entry and the proof index, records that this audit closed Kicksecure/privleap#11 after the maintainer confirmed the fix on his branch, and carries DemiMarie's 18 December comment on QubesOS/qubes-app-linux-split-ssh#3 onto the two pages that track that finding. Nothing was pushed, posted or mailed.

## Publish

- The docs loop publishes this lane with `docs_publish.py`. The base is the lab checkout's HEAD and its `origin/main` at 21:15 UTC, `1adebf465` (20:48:47 UTC). At 21:5x UTC HEAD was `48d543765` (the submissions list of 21:17 UTC, a data mirror and an ops sync; none touches the 5 files), and `git apply --check` passes there.
- The push gate `verification/maintainer-triage/check_index.py` passes with the patch applied: "PASS: 89 linked issues (including log-only #9084), 7705 local review links present, GUI fix coverage truthful" (7703 on the base; the two new index rows add two local links). `pytest -q test_index.py`: 14 passed.
- No proof folder needs publishing: the two Tor Browser proof folders are already in the tracker (`14cabb9b3`).

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt, byte for byte the artifact of the last council round |
| `BASE.txt`, `FILES.txt` | Base commit and the 5 changed files |
| `PLAN.md` | The problem, options A to C, and the choice (B) with its evidence |
| `NOTES.md` | The source and check time of every new fact, and the check results |
| `renders/<file>/before/`, `renders/<file>/after/` | For each changed file: `desktop-light.png`, `desktop-dark.png`, `phone-light.png`, `phone-dark.png` and `desktop-light-details-open.png` (full pages, 1280 and 390 px, capped at 16000 px; the after-renders of the README and the proof index also have 4000 px tiles) |
| `renders/changed-spots/` | Close-ups of every changed spot, before and after, in light and dark at desktop and phone width: the README's new paragraph, the two index rows, advisory 62's privleap row, UPSTREAM-STATUS.md's opening paragraph, split-ssh row and disclosure line, and advisory 33's upstream table |

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | 18 December entry: one paragraph on the Tor Browser freeze investigation (the forum report, 116 starts on one bare-metal Qubes OS 4.3.2 machine and 20 on a second with no freeze, no cause or responsible project known, nothing sent upstream, the audit notes with the test record, the capture kit and the three side issues, and why none of it is a security issue), and its link definition `[tb-freeze]` | docs/audits/tor-browser-preloaded-freeze-2026-12-18.md and the two proof READMEs (tracker commit `14cabb9b3`, 18:58 UTC) |
| proofs/README.md | Two rows for the records that reached the tracker inside the findings commit, which adds no index row: the reproduction attempt with the capture kit, and the AMD Zen 5 batch. Their first column says `none, a forum report`, because no pull request or issue exists for them | the proof folders' titles |
| advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-...md | Row 14 `privleap`: #11 closed as completed by this audit on 18 December, the two commits on the developer's branch and what each does, neither on `master` yet; the table's date moved from 17 to 18 December after every other row was checked against the 20:30 UTC snapshot (open items still open, closed items absent, no new maintainer comment except DemiMarie's on qubes-builder-gentoo#15 of 17 December, which the row already carries); the model line names this update | JUDGE-QUEUE/done/CLOSE-PRIVLEAP11-20261218.md and the posted comment; the anonymous GitHub API (closed, completed, 21:13:39Z, by faycalbaklouti) |
| advisories/UPSTREAM-STATUS.md | Opening paragraph: GitHub was checked again at 20:30 UTC (the mail and list checks stay at 05:57 UTC). split-ssh row: DemiMarie's 18 December comment, quoted, and "No revision yet." Disclosure sentence names the update. The counts don't change: the finding stays under "fix under review" | GITHUB-SNAPSHOT taken 20:30:01Z; snap.py since 05:57 shows no other maintainer comment on the page's findings (labels on #11423 and #11424 don't count there) |
| advisories/02-outside-threat-model-worth-fixing/33-MEDIUM-OPTIN-split-ssh-...md | Upstream table: date moved from 17 to 18 December (every other row checked against the snapshot), the split-ssh option files row quotes DemiMarie's comment; the model line names this update | the same snapshot |

## Not changed, with the reason

- No package, bulletin or advisory changed: at 21:21 UTC the R4.3 dom0 `current` repository still had Xen 4.19.6-7, `qubes-gui-daemon` 4.3.20, kernel 6.18.64-1, kernel-latest 7.3.5-1 and kernel-612 6.12.118-1, and none of the QSB-129 kernels, Xen 4.19.6-8 or -9 or the GUI daemon 4.3.21; qubes-secpack `main` is still `32b11ee0` (QSB-132), and the newest XSA is XSA-552. So README section 1a, SECURITY.md and the update part of WORKAROUNDS stay.
- WORKAROUNDS.md gets no section for the Tor Browser freeze: the audit page calls its workaround (turning preloading off) unverified, because no freeze occurred, and the page promises tested workarounds.
- #11425 pages (README, WORKAROUNDS §26, proof page): besendorf's comment of 16:37 UTC only points to his 17 December analysis on openqa-tests-qubesos#69 (xorg-server 26.1.0-1 still provided the old ABI version strings, so pacman accepted it; Qubes needs to update the ABI dependencies and rebuild gui-agent-linux). The fix state is unchanged: qubes-gui-agent-linux#282 is open, and no rebuilt package exists.
- The README's community-projects row (section 2) says we closed privleap#12 unmerged and makes no claim about #11, so it stays; the status table of advisory 62 is where #11's state lives.
- docs/submissions.md is regenerated every 4 hours by a tool and will show privleap#11 as closed on its own; it is not edited by hand.
- The advisory index's "Status changes by date" ends on 12 December by design; later changes live in the README's dated entries.
- The two Tor Browser proof READMEs and the audit page were published at 18:58 UTC with their own review and need no status change.

## What I couldn't verify

- Replies to private reports (Xen and SecureDrop security teams): this lane can't read the audit's inbox; the upstream-status page's 05:57 UTC check stands for mail, which the page now says.
- Maintainer activity after the snapshot of 20:30 UTC, except privleap#11, which the anonymous API confirmed closed at 21:13:39 UTC.

## Owed to maintainers

Not a docs item, but for the orchestrator: DemiMarie's comment on qubes-app-linux-split-ssh#3 (20:17 UTC, "I would switch to Python for this.") is a maintainer's review remark on our open security fix and has no answer yet. The snapshot of 20:30 UTC shows no other unanswered maintainer comment on our items; besendorf's pointer on #11425 (16:37 UTC) asks nothing.

## Follow-ups

1. proofs/README.md keeps its 53 style-check failures and its table-width render error, all on the base (the previous refresh's follow-up 1); the two new rows add none.
2. Proof folders published inside a findings commit still get no index row (the previous refresh's follow-up 3); this refresh added the two rows by hand.

## Checks

- style-check `--kind issue --repo faycalbaklouti/qubes-os-security-lab` on all 5 files: 0 failures on 4 files; proofs/README.md keeps its 53 base failures (follow-up 1), and the two new rows add none. No file has a warning its base didn't have: UPSTREAM-STATUS.md's opening sentence was split and its disclosure sentence kept to the checker's S6 limits (35 words, 5 clauses), the README keeps its 4 base warnings (W11 in "The audit in numbers"), advisories 33 and 62 keep their 18 and 39.
- render_md.py `--check`: 0 errors on 4 files; proofs/README.md keeps its one base error (table width). No new warning on any file.
- Push gate: PASS on the base and with the patch (89 linked issues; 7703 and 7705 local links); `pytest -q test_index.py`: 14 passed.
- Renders: full pages before and after for all 5 files, and close-ups of every changed spot in light and dark at desktop and phone width, taken again after the council cuts. The index table scrolls sideways on a phone as it did before; everything else reads well at both widths.
- docs.patch is byte for byte the round-3 input (`cmp` by sha256) and equals `git diff` of the clone; it applies on the lab tracker's HEAD `48d543765` (checked with `git apply --check`).
- The added lines name no lab host, IP address or instance, and no internal lane or item ID.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, docs.patch, with PLAN.md, NOTES.md and three close-ups as context | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 8 of 10 cuts taken (3 adapted: the 116 starts include 4 Firefox ESR starts, so "no browser froze" stays; no possessive on "browser"; "fixed both parts" stays), 2 rejected (existing sentences of UPSTREAM-STATUS.md outside the update). The reader asked what rules out a security impact, so the README sentence now gives the audit page's reason |
| 2 | prose, docs.patch, with the round-1 answers | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 4 of 4 cuts taken (the privleap sentence split so each has two code identifiers, three shorter phrases) |
| 3 | prose, docs.patch, with the round-2 answers | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 0 of 4 cuts applied: last round, and docs.patch is its input byte for byte (sha256 prefix `65a7d5d9d2f3805f`); two cuts repeated round-1 rejections, two would change existing text outside the update |

Round 1 also served as the plan review, with PLAN.md as its context, as in the previous refreshes. `git diff --shortstat` stayed at 5 files changed, 14 insertions(+), 9 deletions(-) through all rounds, because every council edit changed words inside existing lines. The rounds and every RESPONSES.md are in `/srv/lanes/council/DOCS-REFRESH-20261218-2114/round-N/` on aws2 and `COUNCIL/DOCS-REFRESH-20261218-2114/round-N/` on the lab host.

## Duplicates

This is a tracker docs edit, not a PR, issue, comment or mail, so no judge-queue item was created. The previous refresh is published (`d149e8a11`), and so is the Tor Browser write-up (`14cabb9b3`). No other unpublished docs lane touches the 5 files for the facts added here; the two superseded docs lanes the previous refresh named (DOCS-README-STATUS-20261217 and DOCS-UPSTREAM-STATUS-20261217-1430) still need marking superseded and must not be published by hand, as it said.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, every page edit, PLAN.md, NOTES.md, RESPONSES.md and this summary | Claude Fable 5.1 (`anthropic/claude-fable-5-1`: PI_MODEL of the session, provider anthropic; the writer gate moved the lane from Fable 5.2 to Fable 5.1 at start, family.note 21:14:59Z; no refusal fallback answered any turn) |
| Council critic (cut and reader), rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Style, render, gate and apply checks | style-check, render_md.py, check_index.py and git; no model |
