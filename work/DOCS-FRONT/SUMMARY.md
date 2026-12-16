# DOCS-FRONT: rewrite of the tracker front pages

This lane rewrote the three front pages of the public tracker `faycalbaklouti/qubes-os-security-lab` for clearer prose and a clearer rendered page: `README.md`, `SECURITY.md` and `advisories/README.md`. The publisher applies `docs.patch` through the tracker gate. Nothing was pushed, posted or mailed from this lane, and no VM or lab was started.

Council round 11 ended `clean (0 open reader points)`. The orchestrator granted it after `council.py` began to gate tracker pages on reader question 1 only. The round was cut-only, with a reader test. `docs.patch` holds round 11's cut texts with the decisions below. It also holds corrections from tracker changes of 16 December that no critic has seen. They are listed first under "Facts corrected". STATUS is `done`.

## Files in this folder

| File | What it is |
|---|---|
| `docs.patch` | `git diff` of the three pages against the base commit: 3 files changed, 1262 insertions(+), 184 deletions(-), sha256 `2c7aa5f7cee986a1ffc683489e0cd3f20d72b382a429f662c7a919595287ca6f`. `git apply --check` passed on the lab host's tracker at `f1f19405b` (16 Dec, 03:14 UTC). |
| `BASE.txt` | Tracker `main` at `32b422b233e5f617b298b99175dc80ff524f0dfe` (15 Dec, 23:30 UTC). The three pages are byte-identical there and at the last tracker commit checked, `f1f19405b` (16 Dec, 03:14 UTC). |
| `FILES.txt` | The three changed files |
| `renders/` | For each page: the desktop light screenshot before (base) and after, and one phone light screenshot after. Screenshots stop at 16000 px. The full renders, with the dark variants, the open folds and the tiles, are on aws2 in `/srv/lanes/DOCS-FRONT/render/r12/`. |
| `NOTES.md` | Lane notes: every `skills loaded:` line, the round results, and the reflection-fork incident of 14 Dec |
| `PLAN.md` | The plan of round 1 with its options and the choice |

The council record is in `/srv/qubes-lab/runs/completion-20261212/COUNCIL/DOCS-FRONT/round-1` to `round-11`. Rounds 10 and 11 have the cut and reader prompts, one file per cut critic and reader, the cut texts, `SUMMARY.md` and `RESPONSES.md`. `round-11/RESPONSES.md` records every decision of this round with its source.

## What the pages are now

### README.md

- The first screen says what the tracker is: an independent, AI-assisted audit of Qubes OS 4.3.2, not an official bulletin. It says how many security effects the audit reproduced live and which of them Qubes fixed. It then points to the official updates, the self-checks and workarounds, the advisory index and the submissions page, followed by the confidentiality note.
- Section 1 keeps the ranked table of the eleven live effects. Each row opens with a bold title and the fix status in italics. Then comes the effect with its attacker, setup and limits, and then how it was proven, with its evidence tier and lab assistance. The right column holds the advisory, the upstream issue and PR with their states, and the patches.
- Section 1a puts the five official bulletins (QSB-126 to QSB-130) in one table. Numbered steps follow to check, install, restart and verify, then the credit lines of QSB-127, QSB-128 and QSB-129. Sections 1b and 1c keep the findings of 12 and 14 December as two-column tables.
- "Recent changes" carries the dated news of 14, 15 and 16 December. Its tables list the nine reports added on 15 December and the seven added on 16 December.
- Section 2 keeps one row per advisory, ranked, with its limits in the row and the later end-to-end runs named with their environment and proof links. The 11 December audits, the 12 December wave, the QSB-precedent mapping and the instruction-pointer question follow. Long detail sits in folds whose summaries say what they hold.
- Section 3 is a table of the indexes and record pages, then "The audit in numbers", then the package record behind the live tests and the review record, both folded.
- All link targets are reference definitions at the end of the page. Every base link target, trace and permalink is kept, except `qubes-vmm-xen#228`, whose only sentence round 10 removed.

### SECURITY.md

- The page opens with what is published and that it is not official. A "Where to start" table follows. Then come short sections on why everything is published, evidence levels, withdrawn patches, refuted and downgraded claims, reports sent upstream, contacting the Qubes security team, the official bulletins and credentials. The claims section has a table of ledgers, and the bulletin section a table of five bulletins.
- The hand-kept pull-request table of earlier drafts is gone, in favor of the generated submissions page.

### advisories/README.md

- The page opens with what the reports are and what to do first. A table of the five folders with their counts follows: 9, 76, 3 and 4 reports, and 7 retracted, as of 16 December. Then comes one short section per folder. The instruction-pointer question with its pre-fix paths, the withdrawn claims with the source bugs that remain and the five matching bulletins follow. The dated status changes come last, each day in its own fold.

## Round 11: what was taken

| Page | Cut by | Cuts | Answer-6 deletions |
|---|---|---|---|
| README.md | GPT 6.3 Astra | 29 of 30 taken as written; cut 30 did not apply (quote escaping) | 5 of the 35 quoted sentences |
| SECURITY.md | Gemini 4 Neon (Astra returned no edits) | 1 of 1 | 3 of the 11 quoted sentences |
| advisories/README.md | GPT 6.3 Astra | 33 of 34 taken as written, cut 7 repaired; cut 13 was corrected afterwards | 2 of the 8 quoted sentences |

- The rule comes from `council.py` and the orchestrator's note for this round. Each cut text is the page, and a cut is undone only where it removed a required fact or broke a sentence. Sentences the reader quoted in answer 6 are deleted unless they hold a required fact.
- README cut 10 and index cuts 5, 8 and 9 are taken as written. The eleventh session had declined them only for D0 warnings, which is no reason under that rule. Index cuts 5 and 8 repeat round-10 index cuts 9 and 13, so those two are settled too. Their warnings are answered under "Checks".
- Index cut 7 deleted ", which share the number 67," together with the comma between two report links. The list has that comma again.
- The answer-6 deletions remove only sentences that point elsewhere and hold no fact of their own. On SECURITY.md, the links of the deleted sentence stay in the "Where to start" table. The two QSB-129 credit sentences of the index stand word for word in README section 1a, which the index links.
- README cuts 2 and 20, index cut 24 and the SECURITY.md deletion left trailing spaces, which were removed.

## Facts corrected, with sources

### After round 11, not seen by a critic

- XSA-552. One sentence now follows the XSA list in the source-fixes row of README section 2 and in the Xen section of the index. It says "XSA-552 of 15 December fixes the race that `11327-02` fixes" and links the retracted page `00c`. The source is `RETRACTED-00c-...md`, line 41: XSA-552 "fixes the race of the second defect above, which the patch `11327-02` of this repository fixes as well". Without the sentence, the list implied that no Xen advisory covers `11327-02`.
- Retracted pages. "The seven retracted advisories remain unchanged" is now "The seven retracted advisories are: ...". Tracker commit `2a23142c` rewrote all seven on 16 Dec at 00:33 UTC. Line 3 of `advisories/retracted/README.md` links their earlier wording at `32f9e19e`.
- Four reports of 16 December arrived after the round's input: `66-MEDIUM` in tracker commit `2cb48f3b1` at 02:18 UTC, and `80-HIGH-UPSTREAM`, `81-HIGH-UPSTREAM` and `82-LOW-OPTIN-UPSTREAM` in commit `fae166efb` at 02:24 UTC. Tracker `main` at `538c83c0` has 76 reports in folder `02`. So the README link table and the index folder table say 76, not 72. The index's 16 December list names seven reports. Its count of reports without an instruction-pointer check is 26, not 22, because none of the four links such a check. The 16 December table of the README has one row per new report, taken from the lead, table and fix-state section of each report.
- QSB-130. Reports 80 and 81 describe XSA-537 and XSA-538, so three statements were no longer true. The README said "Neither is reported here", the index "neither reported here", and SECURITY.md said that four bulletins cover issues the repository describes. QSB-130 now has a row in all three bulletin tables. README section 1a says "All five bulletins". Its steps give the Xen threshold of QSB-130, `4.19.6-8`. They also give the repository state of 16 December from the fix-state log of report 80, taken at 01:16 UTC: 4.19.6-8 was in both testing repositories and `current` still had 4.19.6-7. The steps also add the Anti Evil Maid reseal of QSB-130, and the precedent mapping names QSB-130 too. Sources: QSB-130 on `qubes-secpack` `main`, read on 16 December ("All supported Qubes OS releases are affected", "Xen packages, version 4.19.6-8", "XSA-538 affects only AMD systems"), and reports 80 and 81.

### Before round 11 (tracker commits since the base)

- Folder `02` held 72 reports, not 69: `77-LOW`, `78-LOW` and `79-LOW-UPSTREAM` were added on 16 December between 00:34 and 00:48 UTC (commits `0b6d415f`, `105d9c32`, `30df593d`). The index links them beside the five reports of 15 December.
- The index counted 19 reports added after the instruction-pointer runs. None of the three new reports links such a check, so the count became 22.
- README "Recent changes" got a 16 December entry. Each row states what breaks, the precondition, the evidence tier and the fix state from the report's own lead, table and "Fix state" section.
- The 15 December OpenBSD row now says that this audit reported the missing fix as `Nio692001/qubes-bsd-guests#1` on 15 December (opened 22:27 UTC; GitHub snapshot of 00:55 UTC and `docs/submissions.md` of 00:56 UTC).

### Checked, no change needed

- Issue and PR states: between the GitHub snapshots of 15 Dec 22:47 UTC and 16 Dec 01:58 UTC, only two items of a test repository left the open list, and the pages name neither. `docs/submissions.md` has not changed since 16 Dec 00:56 UTC. `qubes-issues#11407` and `qubes-core-admin-linux#255` are still open.
- Package repositories at 16 Dec 01:55 UTC (R4.3 dom0): `current` has Xen 4.19.6-7, `qubes-db` up to 4.3.3, `qubes-gui-daemon` up to 4.3.18, and the kernels 6.18.64-1 and 7.3.5-1. The fixed kernels 6.18.66-2 and 7.3.7-2, `qubes-gui-daemon` 4.3.20 and `qubes-db` 4.3.4 were still only in `current-testing`.
- The folder-02 reports that the tracker rewrote on 16 December and that the pages cite (01, 04, 05, 07, 18, 20 and 21, and the retracted pages) agree with the pages.
- The tracker commits after `538c83c0` up to `f1f19405b` (03:14 UTC) add proofs and an ops sync only, and change no count.

### Rounds 2 to 10 (earlier sessions; each round's `RESPONSES.md` lists its sources)

- QSB-130 (15 Dec) covers XSA-537 and XSA-538 (`QubesOS/qubes-secpack` `main` `030c4f22`); since 16 December, reports 80 and 81 describe them (see above).
- The XSA mapping: Xen `4.19.6-7` carries only the `11327-01` fix; XSA-542, XSA-548, XSA-550 and XSA-551 describe `11327-06`, `-04`, `-03` and part of `-05`; XSA-549 is Advisory 45 (`verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md`).
- Issue and PR states (closed `#11317`, `#11323`, `#11324`, `#11326`, `#11327`, `#11329`; merged `qubes-core-qubesdb#86`, `qubes-linux-kernel#1426`, `qubes-core-admin#1009`, `qubes-core-admin-linux#254`, `qubes-mirage-firewall#241`, `qubes-shared-folders#29`, `ansible-qubes#23`, `qubes-pass#16`; `#11391` reopened on 15 Dec) from `docs/submissions.md` and the GitHub snapshot.
- The maintainer-tracker counts of 14 Dec and the inventory of 11 Dec (`verification/maintainer-triage/README.md`), the 405 patch files of 10 Dec (`patches/verified/README.md`), the patch counts `s6` 23 and `p5` 15, and the 73 advisories of the instruction-pointer runs (66 older reports plus 7 retracted pages).
- Per-row limits restored where drafts had dropped them: lab assistance for ranks 1, 4, 9 and 11, the Trace 39 baseline, the Arch template RPM builds, "no run-time workaround for PCI or Windows qubes", the Advisory 37 and `0013` evidence limits, and the folder-01 rule that applies to folder 01 only.
- Corrections from linked pages (round 6): the Devuan row (only `/rw` lacks `nodev`; the 5-of-5 and 0-of-5 numbers describe a restart of `qubes-network` while `qubes-firewall` is down), Advisory 07's live run of 12 Dec (`qubes-issues#11398`), all 18 historical bundles withdrawn, Trace 65, and the Whonix installer's `where /r C:\` search on Windows 11 (`[bug:low]`).
- The eight reports of 15 Dec 17:05 to 17:29 UTC and the fourth folder-04 report of 15 Dec 23:30 UTC, with their preconditions.
- Rank 1 (the paired HVM qube keeps the mapping), rank 5 (audio injected in dom0, no physical microphone), the `0013` crash of 15 Dec nested under KVM, and the later end-to-end runs named in the section 2 rows (Advisories 33, 39 to 41, 48, 51 to 56, 59, 61 to 65), each from its proof README and `proofs/README.md`.
- Round 10 restored README rank 7 ("while Qubes shows it as blocked", the security ground of the row) and rejected a cut that made dom0 identify each window's qube. In the index it restored "microphone audio" and "analyzed", and kept the 24 patches of 12 December in `patches/.../final-completion-20261212/`.

## Not verified, kept as the base had it

- The Wyng row's `securedrop-client` counts `21+110+6+30`: Advisory 55 has "`257` passed" for the `securedrop-workstation` suite, but no page writes out the client counts, so their unit is unknown.

## Follow-ups outside this lane

- `render_md.py` drops the last line of every `console` code block, both nested in a list and at top level, while `sh` blocks render in full. A three-line sample reproduces it. So in the renders, step 1 of README section 1a shows two of its three `rpm -q` commands, although the Markdown has all three. The round-11 renders had the same gap. This is for the owner of the render tool.
- Gemini 4 Neon made the cuts of SECURITY.md in rounds 10 and 11, because `council.py` moves on to it when GPT 6.3 Astra returns no edits. All five were deletions, and Claude Opus 5.5 checked each before taking it, so no word on the page was written by a Gemini model. The footer names the step. Whether deletion-only cuts by a Gemini model fit the rule that Gemini never writes user-facing docs is the orchestrator's call.
- `patches/WITHDRAWN.md` (last changed 10 Dec) lists neither the `@dispvm` source-rule patch of advisory 20 nor a bridge-device patch, although the README records the first one as withdrawn.
- SECURITY.md has no "Where to start" row for `proofs/README.md`, doesn't name the mailing-list reports in "Reports sent upstream", and keeps bare issue numbers (`#11315`, `#11316`, `#11328`) in its bulletin table.
- Two reports share the number 06 and two share 67. Round-11 cut 7 removed the index's note on 67, so the index explains neither.
- Advisory 45 still says `0013` "has not been triggered on a running hypervisor" and keeps it out of folder `01` for that reason. The proof of 15 Dec triggered it nested under KVM, so the page and its placement need a fresh look by the advisory's owner.
- Advisory 62 still says nothing in it ran in a live Qubes qube and that no Gentoo, Whonix or Kicksecure qube was booted (its lines 13 and 93). The proofs of `rust-vmm#1`, `qubes-gentoo#41`, `qubes-issues#11387`, `tor-control-panel#7` and `open-link-confirmation#6` record later runs.
- `65-MEDIUM-...md` still describes the recursive `C:\` search of the Whonix installer as a cross-user escalation. The Windows 11 proof of `Whonix-Installer#5` supersedes it.
- The folder-02 index lists none of the twelve reports of 15 and 16 December (last changed 14 Dec), and the folder-04 index lists only the three qubes-mcp pages.
- The bulletin table of the folder-02 index (line 73) still says the Split-GPG trust change was "not shown live". Advisory 07 records the live run of 12 December.
- `qubes-issues#11391` carries the maintainer labels `security` and `P: major`, while the tracker files it as `[bug:mid]` in folder `02`. This lane didn't reclassify it.
- The README links the `docs/` folder instead of `docs/aws-qubes-lab.md`, because `style-check` fails on the provider name in that file name.
- The folder-01 table of the index says what was shown live, but not whether each problem is fixed in the current packages. The ranked overview has the status per row.
- The round-11 README reader asked how the eleven ranked findings were chosen and why some default-install findings sit in folder `02`. The opening of section 2 and the precedent mapping answer it, but one sentence near the ranked table would answer it where the question arises.
- The `#11407` row of README section 1c describes the second internal disk only. The SD card route is the 16 December row of `66-MEDIUM`.

## Checks on the final pages

- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on all three pages. There are 5 warnings on README.md, 0 on SECURITY.md and 9 on advisories/README.md. The corrections made after the round add no warning.
  - README line 52 (W11, three repository names): round-11 cut 10 as written. The three names are the repositories a user looks for.
  - README lines 292, 294, 296 and 300 (W11): base wording in "The audit in numbers". They give exact package versions and patch file names that a reader has to find.
  - Index line 41 (W12, "this repository's ... Qubes' assessment"), line 45 (W11, `%qubes`, `NOPASSWD: ALL` and `/etc/sudoers.d/qubes`) and line 49 (S11, three parentheses): round-11 cuts 5, 8 and 9 as written. The identifiers are the group, rule and file a reader checks, and the parentheses name each forum topic's method and the trace.
  - Index line 98 (W11): round-11 cut 18 rewords a sentence that already carried this warning. It maps XSA numbers to patch IDs.
  - Index lines 59, 96 (two warnings), 104 and 108 (W11): wording from before this round. They name the retracted page IDs, the patch directory and patch numbers, the two repositories and the record pages that a reader looks up.
- `render_md.py --check`: 0 errors on all three pages, so every link and anchor resolves, the new report links included. Its warnings are heuristics on the Markdown source (rows over 400 characters, long link syntax in a cell). The rendered pages were measured at 390 px: 0 of 12, 0 of 3 and 0 of 8 tables scroll sideways.
- `verification/maintainer-triage/check_index.py`: PASS (89 linked issues, 4645 local review links). `test_index.py`: 10 passed.
- Scan for lab host names, IP addresses, instance IDs and lane names: the only hits are the Tor version `0.4.9.15` and `127.0.0.1`, both in the base text.
- Screenshots looked at: for the README, the first screen on desktop in light mode and on a phone in dark mode, section 1a on desktop in light mode, and the 16 December table on desktop in dark mode. For SECURITY.md, the whole page on desktop and on a phone, both light. For the index, the first screen on desktop in dark mode, folders 02 and 03 on a phone in light mode, and the bulletins on a phone in dark mode.

## Council

| Round | Kind | Valid critiques | Result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Claude Opus 5.5 | blocking, 4 points |
| 2 | prose | GPT 6.3 Astra (8), Gemini 4 Neon (6) | cut off before `SUMMARY.md` when the fifth session ended |
| 3 | prose | GPT 6.3 Astra | incomplete, 8 points; both Gemini critics timed out |
| 4 | prose | GPT 6.3 Astra | incomplete, 4 points; both Gemini critics timed out |
| 5 | prose (arbiter round) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 13 points |
| 6 | prose | Gemini 4 Neon | incomplete, 6 points; Astra failed, Carbon timed out |
| 7 | prose | GPT 6.3 Astra, Gemini 4 Neon | blocking, 13 points; Carbon timed out |
| 8 | prose | GPT 6.3 Astra (APPROVE), Gemini 4 Carbon (ready), Gemini 4 Neon | blocking, 4 points, all from Neon |
| 9 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 13 points |
| 10 | prose, cut-only with reader test (granted) | cuts and readers: GPT 6.3 Astra (README, index), Gemini 4 Neon (SECURITY.md) | `blocking (4 open reader points)`, each a "not stated" about a change; every reader restated its page |
| 11 | prose, cut-only with reader test (granted; tracker pages gated on reader question 1) | cuts and readers: GPT 6.3 Astra (README, index), Gemini 4 Neon (SECURITY.md; Astra returned no edits) | `clean (0 open reader points)` |

Every point of rounds 1 to 9 is answered in that round's `RESPONSES.md`, and every cut and reader answer of rounds 10 and 11 in `round-10/RESPONSES.md` and `round-11/RESPONSES.md`.

## Models

| Step | Model |
|---|---|
| Drafts of the three pages (14 Dec 19:28 UTC to 15 Dec 07:59 UTC, attempts 1 to 3) | Claude Fable 5.2 |
| Edits, attempt 4 (15 Dec 09:46 to 10:00 UTC) | Claude Fable 5.1, chosen by the writer gate |
| Edits of rounds 2 to 11, the corrections after round 11, the round responses, this summary and the notes (from 15 Dec 10:33 UTC, attempts 5 to 12) | Claude Opus 5.5, chosen by the writer gate while Fable 5.2 access is constrained |
| Plan critique (round 1) | GPT 6.3 Astra, Claude Opus 5.5 |
| Prose critiques (rounds 2 to 9) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, as the council table shows per round |
| Cuts (rounds 10 and 11): deletions and short replacement phrases, applied by `council.py` | GPT 6.3 Astra (README.md and advisories/README.md in both rounds) |
| Cuts (rounds 10 and 11): deletions only | Gemini 4 Neon (SECURITY.md in both rounds) |
| Reader tests (rounds 10 and 11) | GPT 6.3 Astra (README.md, advisories/README.md), Gemini 4 Neon (SECURITY.md) |
| Review of each cut, the restorations, the corrections after the round, `round-11/RESPONSES.md` and this summary | Claude Opus 5.5 |
| Mechanical checks | `style-check`, `render_md.py`, `check_index.py`, `test_index.py` (tools, no model) |

The eleventh session, from 16 Dec 01:20 UTC, and the twelfth, from 02:36 UTC, ran only on Claude Opus 5.5. The eleventh session's transcript has 148 assistant turns, and the last 20 of them ended in provider errors. The twelfth session's has 52 assistant messages up to 03:13 UTC. All of them name `claude-opus-5-5`: one retry moved from the `anthropic` route to the `ai-gateway-anthropic` route of the same model, and no refusal-fallback model answered. Gemini models only critiqued, cut and read, and wrote none of the text. The footer of each page names the same writers, the model whose cuts the page carries, and the same critics.
