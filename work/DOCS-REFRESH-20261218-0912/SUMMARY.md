# DOCS-REFRESH-20261218-0912: summary

The tracker's user-facing pages now show the state of 18 December 2026, about 10:10 UTC. `docs.patch` changes 42 files (244 insertions, 106 deletions) against tracker `main` `ebd9a280f4c7` (BASE.txt). It adds QSB-131 and QSB-132 and the repository state of their packages, the 13 reports of 17 December and the later issues and pull requests, merged and closed items, the AMD Zen 5 results of advisory 77 and drop 2.2 of the OpenBSD template. It also fills in the advisory index and the folder 04 index, which still counted the reports of 16 December. Nothing was pushed, posted or mailed.

## Publish

- The docs loop publishes this lane with `docs_publish.py`. `git apply --check` passes on the lab tracker's newest `main`, `6cb4766cd` (checked at 11:12 UTC); the commits since the base touch none of the 42 files. With the patch applied there, the push gate `verification/maintainer-triage/check_index.py` passes: "PASS: 88 linked issues (including log-only #9084), 7656 local review links present, GUI fix coverage truthful".
- The patch carries the parts of two finished docs lanes that still apply, after a re-check of each fact: DOCS-README-STATUS-20261217 (its README hunks, byte for byte) and DOCS-UPSTREAM-STATUS-20261217-1430 (23 of its 27 files, two of them rewritten: the EXP-U36 audit section and advisory 91). Neither lane is in docs.queue or findings.queue, so nothing publishes them, and after this patch they must not be published by hand: their other hunks conflict with what landed since. Marking both as superseded would prevent that.
- `docs/submissions.md` is generated and stays out of the patch. Its 10:05 UTC refresh changed only the activity time of QubesOS/qubes-linux-kernel#1438.

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch` | The change against BASE.txt, byte for byte the artifact of the last council round |
| `BASE.txt`, `FILES.txt` | Base commit and the 42 changed files |
| `PLAN.md` | Options, the choice, and the decision after round 1 |
| `NOTES.md` | The source and check time of every new fact, and the check results |
| `renders/<file>/` | For each changed file: `before-desktop-light.png`, `after-desktop-light.png`, `after-phone-light.png` (full pages, 1280 and 390 px) |
| `renders/changed-spots/` | Close-ups of all 85 changed spots at 1280 and 390 px, light and dark (340 images) |
| `renders/sheets/` | Contact sheets of those close-ups per page group and variant |

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | Opening: four bulletin fixes (ranks 3, 4, 9, 10), the rank 11 fix still in `current-testing`. Status line: checked 18 December. Section 1a: "All seven bulletins", rows for QSB-131 and QSB-132, the version checks, the repository state of 18 December, the dom0 logout for 4.3.21 and the AEM reseal for QSB-131, Xen 4.19.6-9 and GUI daemon 4.3.21 in the verify step. 1b: "Two are still open upstream, #11406 and #11407"; states on the RPM-keys row (marmarek's "Solved differently" and his backport remark), the USB keyboard row and the copy-out row (#274 closed in favor of fepitre's #276). 1c: #1029 is now the regression tests, the fix is vmm-xen#231 and stubdom-linux#78, and the row says which fix the old proof tested and links the test record of the new fix. Recent changes: entries for 17 and 18 December, and one sentence completing the 16 December entry. Section 2: the Wyng and ISO-builder rows (README-STATUS wording). QSB mapping: 132 bulletins, QSB-131 and QSB-132. Section 3: status page checked 18 December, the folder counts of 18 December. | secpack `32b11ee0`; yum listings of 09:26 UTC; submissions.md; GitHub API for #275, #276, #11404 and #254; status page |
| SECURITY.md | Seven bulletins; rows for QSB-131 and QSB-132 | secpack |
| advisories/README.md | Counts as of 18 December (87 in folder 02, 11 in folder 04); the reports of 16, 17 and 18 December by name, with link definitions; the folder 04 paragraph (qubes-mcp reported on 17 December, seven later reports); the instruction-pointer paragraph's count of reports without that check, 26 to 44 (1 + 9 + 23 + 11); QSB-001 to QSB-132 with secpack `32b11ee`, rows for QSB-131 and QSB-132; #11391 closed on 16 December | `git log --diff-filter=A` add dates; secpack; submissions.md |
| advisories/04-community-projects/README.md | The table lists all 11 reports instead of 3, with each fix state, in two columns (three overflowed a phone); fix states checked 18 December | each advisory's opening and fix state; snapshot; GitHub API |
| advisories/WORKAROUNDS.md | Repository state of 18 December and a QSB-132 row in "Install the official updates first"; section 2 Undo (protection from 18.2 until 4.3.21); section 12 (4.3.20 is in `current`); 14.1 (anaconda-addon#30 merged, no R4.3 package); 18.2 (4.3.21 fixes it, check, workaround, undo and permanent fix); Split GPG (qubes-gpg-split 2.0.89 in the Fedora 44 `current` repository; split-gpg#125 and its difference from the older patch); 25.3 (#6829: the fix pull requests, #1029 as tests, and the test result with builds of both pull requests) | yum listings; secpack; status page; proof pages |
| Folder 04 advisories 01 to 08 and 10 | 02 to 07 and 10: the reports of 17 December with their links (1430 hunks); 06: rated low before filing, file name kept (1430 hunk, from the priority verdict); 08: fwupd/fwupd#11617; 01: drop 2.2 of 17 December still lists errata up to 035 and wasn't installed, no reply on 18 December | done records; snapshot; GitHub API; drop 2.2 files at `59a7bd8d3d` |
| Folder 02 advisories 07, 23, 67, 69, 76, 77, 79, 85, 86, 87-LOW, 91 | 07: split-gpg#125, no `security` label on 18 December; 23: #193 merged and shipped in 4.3.21; 67, 69, 79, 85, 86, 87-LOW: reports of 16 and 17 December (1430 hunks); 76: #11424 and zfs#5 with the test result, replacing "had not reported"; 77: the AMD Zen 5 results in the Classification, a "Shown on AMD" row, the Verified fix row, the untested list and the comment date; 91: the #6768 comment and marmarek's answer (1430 hunk without its "fix in progress", which no source supports) | done records; snapshot; AMD records; zfs#5 record |
| docs/audits pages exp-u33, u36, u37, u39, u41, u43, u48, u49, u50, u52, u55, u56, u62, u64, xen-cpu-mitigations-review | Where each finding went now (1430 hunks for u33, u37, u39, u41, u43, u50, u52, u56, u64); u36: a section on the 17 December runs on 4.3.2 and R4.4 and the 06 (c) rerun, written from the published proofs (the 1430 version said the R4.4 run didn't happen); u48: fwupd#11617; u49: #11424 and zfs#5; u55: both MSI-X reports sent on 17 December; u62: dlm#363 merged; the review page: the AMD measurements of 17 December in five places that said AMD was unmeasured | proofs; done records; submissions.md |
| Two proof READMEs | zpool-import status line (#11424, zfs#5); frame-extents: #193 merged | submissions.md |

## Not changed, with the reason

- advisories/UPSTREAM-STATUS.md: three lanes checked it until 18 December 05:57 UTC. Since then the only event on a thread involving the account is marmarek's comment on QubesOS/qubes-linux-kernel#1438 at 07:15, and that pull request isn't a security finding.
- Dated records: the maintainer-triage table of 11 and 12 December, the submission manifest, the unsent-patch accounting and the coverage pages of 12 December, and the dated Recent-changes entries of 15 December. Their status lines carry their own dates.
- WORKAROUNDS lines that are still true with their dates: the kernel packages of 15 December (still only in testing), `qubes-core-dom0` 4.3.54 and 4.3.55.
- The 15 December README entry says that drop 2 of the OpenBSD template "was checked from its image and source only"; advisory 04/01 later added a live start of drop 2. The entry is dated, so it stays, and the folder 04 index says both drops ran live.

## What I couldn't verify

- Replies to private reports (the Xen and SecureDrop security teams): "no reply yet" rests on the status page of 05:57 UTC and the done records. This lane can't read the audit's inbox.
- The igb RFC thread on lore and the SeaBIOS list after 05:57 UTC (the status page checked both then).
- Whether `qubes-gui-daemon` 4.3.21 is in template repositories; the pages name only dom0, as QSB-132 does.

## Owed to maintainers (not done here: this lane writes docs only)

- QubesOS/qubes-linux-kernel#1438: marmarek, 18 December 07:15 UTC, answering our question whether a test under `qubes/tests/integ/` or the standalone reproducer is enough: "Test in the repo better". Priority: maintainer.

## Follow-ups

1. Advisory 77 keeps its LOW rating, which noted that the default case on AMD wasn't measured. It is measured now; a re-rating is the priority judge's call. The findings table says the AMD results add no finding.
2. Advisory 04/01: drop 2.2 of the OpenBSD template (17 December) may change the fix state. Its files still list errata up to 035 and its recipe has no `syspatch` line, but nobody installed it.
3. No workaround for the Whonix grant-table panic was added to WORKAROUNDS.md: it would switch off a Whonix hardening setting, and nobody reviewed it as advice.
4. Render tool: render_md.py drops the last line of the `console` block in README step 1 (`rpm -q kernel kernel-latest`), on the base and with this patch. The Markdown source has the line; GitHub shows it.
5. Mark DOCS-README-STATUS-20261217 and DOCS-UPSTREAM-STATUS-20261217-1430 as superseded (see Publish).
6. QSB-132 and a separate GUI domain (round 3 reader): the bulletin lists only dom0, and the pages follow it and advisory 08. Whether a GUI domain's template also needs 4.3.21 is open.
7. README 1c row (round 3 reader): it could say in words that the new fix moves the running HVM's traffic, which the linked test record shows. The last round allowed no further edit.

## Checks

- style-check `--kind issue --repo faycalbaklouti/qubes-os-security-lab` on all 42 files: 0 failures on each, and no warning that the base didn't have. The README goes from 5 warnings to 4. WORKAROUNDS keeps its W11 warning on the repository sentence of "Install the official updates first", whose date and wording changed; its identifiers are the package names users type. Every other page has the same warnings as its base.
- render_md.py `--check` on all 42 files: 0 errors, and no warning beyond each base. Rows added to tables stay at or under 400 characters.
- Push gate on the base and on `fbad7fde6`: PASS (88 linked issues); `pytest -q test_index.py`: 14 passed.
- Screenshots: full pages before and after, and close-ups of all 85 changed spots in four variants. I looked at the README, WORKAROUNDS, index and advisory sheets on desktop and phone, light and dark. They led to the two-column folder 04 table and to splitting one long README paragraph.
- The added lines name no lab host, IP address or instance, and no internal lane or item ID.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, docs.patch, with PLAN.md, NOTES.md and two sheets as context | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 8 of 30 cuts taken (5 adapted); reader points led to the 1c wording, the non-default gRPC setup in the folder 04 row and one sentence for the 13 reports |
| 2 | prose, docs.patch, with the round-1 answers as context | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 4 of 12 cuts taken; the reader's question on the HVM proof led to the link to the regression-test record of the new fix |
| 3 | prose, docs.patch, with the round-2 answers as context | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 0 of 7 cuts applied: last round, and docs.patch is its artifact byte for byte (sha256 prefix `abc40e686beea284`) |

The rounds and every RESPONSES.md are in `/srv/lanes/council/DOCS-REFRESH-20261218-0912/round-N/` on aws2 and `COUNCIL/DOCS-REFRESH-20261218-0912/round-N/` on the lab host. Round 1 also served as the plan review, with PLAN.md as its context, as FINDINGS-UPSTREAM-STATUS-20261218 did. `git diff --shortstat` went from 244 to 245 insertions over the rounds (106 deletions throughout); the added line is the link definition of the new test record.

## Duplicates

This is a tracker docs edit, not a PR, issue, comment or mail, so no judge-queue item was created. The only other unpublished docs patches on these pages are the two lanes under Publish, whose valid parts this patch carries.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, page edits, PLAN.md, NOTES.md, RESPONSES.md and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; all assistant messages of this session, provider anthropic; the writer gate found Fable unavailable at start, and no refusal fallback answered any turn) |
| Carried hunks | Claude Opus 5.5 in DOCS-README-STATUS-20261217 and DOCS-UPSTREAM-STATUS-20261217-1430, reviewed there by GPT 6.3 Astra |
| Council critic (cut and reader) | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Style, render, gate and apply checks | style-check, render_md.py, check_index.py, pytest and git; no model |
