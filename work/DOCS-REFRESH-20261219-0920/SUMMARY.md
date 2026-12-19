# DOCS-REFRESH-20261219-0920: summary

The tracker's user-facing pages now show the state of 19 December 2026, about 09:40 UTC. `docs.patch` changes 2 files against the published tracker `main` `b9d37b1b3` (BASE.txt). One thing changed what the pages say. On qubes-issues#11422, valpackett answered that the qubes-dev kernel patch the report is about "is probably not going anywhere (as gntdev-dmabuf also requires PVH dom0)" and will be dropped from the branch. valpackett wrote that patch. The upstream-status page now lists #11422 under "Low: maintainer reaction, no fix", its counts follow (14 to 15, 53 to 52; the total stays 104), and the README's 19 December entry has two sentences on the answer. Nothing else since the last refresh made a page wrong (see "Not changed"). Nothing was pushed, posted or mailed.

## Publish

- The docs loop publishes this lane with `docs_publish.py`. The base is the lab checkout's HEAD and its `origin/main` at 09:22 UTC, `b9d37b1b3` (09:19:53 UTC). The checkout's local `main` branch is stale and was not used. At 09:45 UTC the lab tracker's HEAD was `a6416f464` (09:30:57 UTC, a mirror of one `work/` path). It changes neither file, and `git apply --check` passes there.
- The push gate `verification/maintainer-triage/check_index.py` passes with the patch applied: "PASS: 89 linked issues (including log-only #9084), 7737 local review links present, GUI fix coverage truthful". `pytest -q test_index.py`: 14 passed.
- No proof folder needs publishing. The two proof folders of the window, `QubesOS__qubes-core-admin__1047-virt-mode-cache` (`aa2b1991d`, `5712a9cb8`) and `QubesOS__qubes-core-admin__1047-first-listing` (`6154335b4`), are in the tracker with their index rows.

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt, byte for byte the input of the last council round (sha256 `44ae3cc4cd2f18cd42952b6974a067765e5902ed392c50cf4a44d3f5d649827a`) |
| `BASE.txt`, `FILES.txt` | Base commit and the 2 changed files |
| `PLAN.md` | The problem, options A to C, and the choice with its evidence |
| `NOTES.md` | The source and check time of every new fact |
| `renders/<file>/before/`, `renders/<file>/after/` | For each changed file: `desktop-light.png` before and after, `phone-light.png` before and after, and `desktop-dark.png` after (full pages, 1280 and 390 px, capped at 16000 px) |
| `snapscan.py`, `snapfull.py`, `issue11422.py` | The read-only scripts that scanned the GitHub snapshot |
| `renders/changed-spots/` | Close-ups of the three changed spots (README entry, upstream-status count table, the "Low: maintainer reaction" list), before and after, in light and dark at desktop and phone width |

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | The 19 December entry gains a paragraph below its table: "#11422 reports a bug in a patch on the unreleased qubes-dev kernel branch. valpackett, who wrote the patch, answered that it "is probably not going anywhere (as gntdev-dmabuf also requires PVH dom0)" and that they'll drop it from the branch." | valpackett's comment on #11422, 19 December 03:44:16 UTC (GITHUB-SNAPSHOT of 09:13:33 UTC); commit `625da9654a88` "xen/privcmd: fix ioeventfd crash under PV domain", which the issue names as the cause, has author Val Packett, login valpackett (GitHub API) |
| advisories/UPSTREAM-STATUS.md | The #11422 row moves from "Low: no reaction yet" to "Low: maintainer reaction, no fix", with valpackett's answer quoted in full and "The patch is still on the branch." in place of "On 18 December marmarek mentioned valpackett on the issue." Counts: maintainer reaction, no fix 14 to 15; no reaction yet 53 to 52; the Low sections 3 to 4 and 30 to 29. Every heading matches its bullets and the states add up to 104. Opening: "GitHub was checked again at 20:30 UTC and on 19 December at 02:52 and 09:13 UTC" | the same comment; the `qubes-dev` branch head `3d13cb0c61f3` of 14 December still contains `625da9654a88` (GitHub compare API, status ahead, behind_by 0, 09:4x UTC); the page's own definition of the state ("A maintainer answered, but no fix is in progress"); the check of every GitHub item on the page (NOTES.md: snapshot, docs/submissions.md, anonymous API) |

## Not changed, with the reason

- ben-grande approved qubes-core-admin #1046, #1049, #1050 and #1051 (`perf:low`) at 04:02 to 04:13 UTC ("Changes seems correct. I'd batch the optimization calls to an openqa run nonetheless."). No user-facing page tracks these pull requests: the README never listed them, and the proof index rows carry no state. The same holds for the two #1047 revisions for ben, the rust-vmm#1 rebase (still a draft, as advisory 62 and the proof index say) and the reply on #1051.
- The openQA batch run of 19 December (build 202612190520-devel, with #543, #705 and qubes-mgmt-salt#50) ended with "Installing updates failed, skipping the report!". It gave no result, the `openqa-pending` labels are still set, and the pages already say the fixes are queued for openQA.
- No issue or pull request we opened changed state between 01:18 and 09:19 UTC (docs/submissions.md). None of the 202 GitHub items linked from README.md, UPSTREAM-STATUS.md, WORKAROUNDS.md and the coverage page has new activity after 02:52 UTC apart from #11422 and the openQA comments.
- Packages, bulletins and XSAs: unchanged (NOTES.md). R4.3 dom0 `current` still has Xen 4.19.6-7, `qubes-gui-daemon` 4.3.20, none of the QSB-129 kernels and `python3-qubesadmin` 4.3.36. The client's `release4.3` is still at 4.3.36. qubes-secpack `main` is `32b11ee0` (QSB-132), and the newest XSA is XSA-552. README section 1a and its "checked 19 December" dates stay correct.
- The #11422 proof page is a test record without a status line, and the index and the issue link it. WORKAROUNDS' note "On 15 December 2026, `current-testing` had 4.3.55 and `current` still had 4.3.53" is still true.
- No EXP or verification lane gave a verdict since 03:17 UTC, and nothing was retracted. docs/submissions.md is generated.

## What I couldn't verify

- Mail and private reports since the upstream-status page's mail check of 18 December 05:57 UTC: this lane can't read the audit's inbox, and the page keeps that time for mail.
- Activity after the snapshot of 09:13 UTC, apart from the anonymous API reads of 21 items of other people (09:3x UTC) and of the `qubes-dev` branch (09:4x UTC). At 09:45 UTC the API still showed #11422 unchanged (open, two comments, the last valpackett's) and `qubes-dev` at `3d13cb0c61f3`.

## Owed to maintainers

None new from this lane. ben's inline note on #1046 (04:02 UTC) came with an approval and asks nothing. ben's requests on #1047 got the R3 revision and comment at 07:44 and 07:50 UTC, which end with a question to ben ("Should this PR still close #9902?"). valpackett's answer on #11422 asks nothing of us.

## Follow-ups

1. When valpackett drops `625da9654a88` from `qubes-dev`, the #11422 row of the upstream-status page needs its next state, and the issue may be closed. The page now says "The patch is still on the branch."
2. Base findings kept, outside this edit: the README's 4 style warnings and 12 render warnings, and the upstream-status page's 1 style warning, are unchanged from the base.

## Checks

| File | style-check, base to after (failures/warnings) | render `--check`, base to after (errors/warnings) |
|---|---|---|
| README.md | 0/4 to 0/4 | 0/12 to 0/12 |
| advisories/UPSTREAM-STATUS.md | 0/1 to 0/1 | 0/0 to 0/0 |

- style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Diffed finding by finding with line numbers ignored, neither file gains or loses a finding.
- Renders: full pages before and after, and close-ups of every changed spot after the last edit. I looked at the README entry (desktop light and dark, phone light and dark), the count table (desktop) and the "Low: maintainer reaction" list (desktop dark, phone light). Everything reads well at both widths.
- The added lines name no lab host, IP address, instance or internal lane or item ID.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, docs.patch, with PLAN.md, NOTES.md and two close-ups as context | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 1 of 8 cuts taken ("they'll drop it", which names the agent as valpackett wrote it) and 1 adapted ("that it" instead of repeating "the patch"); 6 rejected: 5 rewrote existing text outside this update (the reader, shown the cut text, asked to keep the original wording), and 1 put a false title, "Patch author valpackett", in place of "who wrote that code" |
| 2 | prose, docs.patch, with the round-1 answers | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points, 0 cuts | The reader asked whether "Its author" means the author of the patch or of the issue. Fixed: "valpackett, who wrote the patch, answered" |
| 3 | prose, docs.patch, with the round-2 answers | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 0 of 2 cuts applied: last round, and docs.patch is its input byte for byte; both repeat round 1's rejected false title, and neither corrects a fact |

Round 1 also served as the plan review, with PLAN.md as its context, as in the previous refreshes. `git diff --shortstat` stayed at 2 files changed, 8 insertions(+), 6 deletions(-) through all three rounds. The rounds and every RESPONSES.md are in `/srv/lanes/council/DOCS-REFRESH-20261219-0920/round-N/` on aws2 and `COUNCIL/DOCS-REFRESH-20261219-0920/round-N/` on the lab host. The upstream-status page's disclosure sentence ("Claude Opus 5.5 wrote this page and ran its checks, ... and GPT 6.3 Astra reviewed each") stays accurate for this update.

## Duplicates

This is a tracker docs edit, not a PR, issue, comment or mail, so no judge-queue item was created. The previous refresh is published (`d206d5b5d`), and no other docs lane has run since then.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, both page edits, PLAN.md, NOTES.md, the RESPONSES.md of each round and this summary | Claude Opus 5.5 (`ai-gateway-anthropic/claude-opus-5-5`: PI_MODEL of the session; all 55 assistant messages of the transcript at 09:46 UTC; the writer gate moved the lane from Fable 5.2 to Opus 5.5 at start, family.note 09:20:49Z; no refusal fallback answered any turn) |
| Council critic (cut and reader), rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Style, render, gate and apply checks | style-check, render_md.py, check_index.py and git; no model |
