# DOCS-REFRESH-20261221-0954: summary

On 21 December 2026 between 08:38 and 10:11 UTC the audit opened seven Qubes issues for Xen and Linux bugs (#11431 to #11437), rewrote the descriptions of #11369 and #11420, and wrote to the Xen security team again about #11325 (rank 1). Ten tracker pages said something old or incomplete about this. Advisory 79 still said "No Qubes OS issue has been filed", the Xen report rows linked no Qubes issue, and three pages dated the first #11325 report to 10 December although it went out on 2 December. `docs.patch` updates the ten pages against the lab tracker's `main` `732556ffc` (BASE.txt) and adds a "21 December 2026" entry to the README. Nothing was pushed, posted or mailed.

## Before publishing: refresh docs/submissions.md first

The tracker gate's `verification/maintainer-triage/check_index.py` requires every issue that README.md links to be listed on `docs/submissions.md`. That generated page was last regenerated at 04:06 UTC (cb8fc7901), before the seven issues existed. With docs.patch applied to the current page, the gate fails with "FAIL: linked issues: missing=[], unexpected=[11431, 11432, 11433, 11434, 11435, 11436, 11437]", and two tests of `test_index.py` fail for the same reason. With the seven issues listed, it passes. In this lane's clone, seven rows added to the page gave "PASS: 96 linked issues (including log-only #9084), 7742 local review links present, GUI fix coverage truthful" and 14 of 14 tests, and the page was restored afterwards (10:40 UTC). So the orchestrator should run `refresh_submissions_job.py`, which needs the GitHub token this lane doesn't have, or wait for its next run, and then apply docs.patch.

## Publish

- Base: `732556ffc` (09:54:35 UTC), the lab checkout's HEAD when the lane cloned it. At 10:52 UTC the lab HEAD was `0c3956a91` (10:50:29 UTC). Between the two, none of the ten files and not `docs/submissions.md` changed, and `git apply --cached --check docs.patch` passes on both commits with a temporary index.
- `secret_scan.py` with the change staged in the clone: "PASS: 32023 staged/outgoing paths scanned; no credential or VM machine-ID patterns matched".
- The added lines name no lab host, IP address, instance ID or internal lane name (regex scan of the `+` lines).
- No proof folder needs publishing, and this lane wrote none.
- `docs.patch`: 10 files changed, 76 insertions(+), 35 deletions(-), 69958 bytes, sha256 `6b0db37047d063d2a2659fcb434693a88878410254b062b94c5700940020f69d` (same on the lab host).

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | Rank 1: the bug went to the Xen security team on 2 Dec 2026, with follow-ups on 10 and 21 Dec (was "on 10 Dec"). New "21 December 2026" entry: a table of the seven issues with tag, what breaks and the evidence's limits; the #11325 follow-up; the Qubes Windows Tools packages of advisory 67 and #11420; the new #11369 description. Section 2 rows of advisories 37 and 48 link #11437 and #11434 | done/ notes of XEN-QI-15, -14, -9, -45, -2, -5-05 and -4, XEN-QI-32-edit, XEN-QI-55-edit and XEN-11325-followup-mail, with the posted texts (sha256 equal to the done notes); held/XEN-11325-RFC.md step 1 (Sent folder: first mail 2 Dec 14:08 UTC); XEN-RECHECK-20261221 RECHECK.tsv item 1 |
| advisories/UPSTREAM-STATUS.md | Opening: "Eleven more GitHub checks followed, the last on 21 December at 10:30 UTC" instead of the list of check times. Rating note: a later Qubes issue adds its tag to a row without moving it. High ioreq row: title corrected to what advisory 00a says (the HVM qube keeps the page mapped, not the stubdomain), and the 2, 10 and 21 December mails. Rows for the grant-table flush (#11432), FRED (#11431), the single-shot timer (#11433), the device-model ioreq path (#11435, which the #11325 patch doesn't fix) and `bind_pt_irq` (#11437) name their new issue. No count changes: the seven issues add reports to counted findings, or concern `bug:low` items without a Xen security report (#11434, #11436) | same; GitHub search at 10:08 and 10:30 UTC; proofs/xenproject__xen__ioreq-alloc-pages-free-gfn line 9 |
| advisories/01-.../00a-HIGH-...md | "What to do" and the status row: the source check of 21 December 2026 (was 12 December). Upstream history: 2 December gets the issue and the first report; 10 December becomes the follow-up; the 11 December line no longer says "one day after the private report"; two 21 December lines (the follow-up mail, and #11435 as a second ioreq path that this page's patch doesn't fix) | XEN-11325-FOLLOWUP-20261221/FACTS.md; held/XEN-11325-RFC.md; RECHECK.tsv item 1; the #11435 proof page |
| advisories/01-.../README.md | 00a's Upstream list: reported on 2 December 2026, follow-ups on 10 and 21 December, the first two unanswered when the third went out | same |
| advisories/02-.../79-LOW-UPSTREAM-...md | Fix state: the report had no reply by 21 December, and #11431 (`sec:low`) replaces "No Qubes OS issue has been filed" | done/XEN-QI-15-issue.md and its body |
| advisories/02-.../77-LOW-...md | Upstream row and Fix state: since 21 December the #11369 description has the AMD results and asks for eager switching by default in R4.3; no maintainer had commented by then. Model line clause | done/XEN-QI-32-edit.md and its body; snapshot 09:48 UTC (last comment ours, 16 Dec) |
| advisories/02-.../48-MEDIUM-...md | Status table and Fix and upstream: #11434 (`bug:low`) for the two disk-driver crashes; nobody had replied to the disk-driver RFC by 21 December; Linux v7.4 of 20 December fixes neither. Model line clause | done/XEN-QI-45-issue.md and its body |
| advisories/02-.../37-MEDIUM-...md | Status and Upstream tables moved to 21 December 2026 after every row was re-checked; the interrupt bug row adds "Neither had a reply" and #11437 (`sec:mid`) with its new proof page. Model line clause | done/XEN-QI-4-issue.md and its body; snapshot 09:48 UTC (#11354 and qubes-vmm-xen#226 open, unchanged since 16 Dec) |
| advisories/02-.../README.md | Rank 8 (85-MEDIUM) and the 87-LOW row: the Xen reports went out on 17 December 2026 (was "written but not sent"). Row 45: its MSI-X race is the one 85-MEDIUM later showed live (was "never triggered on a running hypervisor"). Rows 37, 48 and 79 link #11437, #11434 and #11431 | done/EXP-U39-XEN-FABLE-mail-08.md and -02.md (sent 17 Dec 14:19 UTC); advisories 85 and 87-LOW Upstream rows; advisory 85 line 74 |
| patches/verified/xen-qemu/README.md | 11325 row: reported on 2 December 2026 and again on 10 December (was "on 10 December"), and "On 10 December marmarek closed" instead of "the same day" | held/XEN-11325-RFC.md step 1 |

## Not changed, with the reason

- WORKAROUNDS.md: no section covers the new issues, and its #11325 lines carry no date.
- Advisory 67: rewritten at 09:43 UTC by its own lane, and it already says what the #11420 edit says.
- SECURITY.md, advisories/README.md, docs/ pages and the dated audit notes: nothing they state changed.
- proofs/README.md: the index of proof folders, which the publisher appends to. Its gnttab row still says "new" as its submission column and the new `pt-irq-device-intx-bounds` folder has no row yet. Both are for the publisher's next proof-folder run.
- docs/submissions.md: generated (see "Before publishing").
- Repository states: no package reached `current` in the window (dom0: GUI daemon 4.3.20, qubes-db 4.3.3, Xen 4.19.6-9; Arch: qubes-vm-gui 4.3.21-1, 4.3.22-1 still only in `current-testing`; listings at 10:06 UTC), so section 1a and WORKAROUNDS §26 stay as they are.
- The openQA bot's summary edits on five of our pull requests (08:31 to 08:32 and 10:51 UTC; comment counts and labels unchanged): no page reports openQA results.
- Two later searches at 10:43 and 10:52 UTC found nothing else, so the UPSTREAM-STATUS line "the last on 21 December at 10:30 UTC" names the check its content rests on. The queue had no new done or held note after 10:12 UTC.
- The Xen per-file wave (XF43), the lab reproductions (XL) and the triage lanes reported internal leads only.

## What I couldn't verify

- Mail after the 21 December follow-up: this lane can't read the mailbox. The pages say the team hadn't answered when the follow-up went out (the follow-up lane checked the mailbox on 21 December).
- Whether anyone answered on xen-devel after the 21 December recheck. The pages say "by 21 December", from that recheck and the issue texts.

## Follow-ups

1. **Refresh docs/submissions.md before applying docs.patch** (above).
2. **Advisory 37's classification**: its lead says none of its bugs "was shown to be a security vulnerability under the Qubes threat model", while #11437 carries `sec:mid`. A re-judge should bring the page and the tag together (AGENTS.md: an issue and its page carry the same kind).
3. **Advisory 45's `0013` sentences** still say the MSI-X race "was not triggered live". Advisory 85 showed it live. The placement text of 45 needs a content pass beyond a refresh.
4. **Items not posted at the last check (10:43 UTC)**: the #11325 body edit (XEN-QI-1-edit, held), the MSI-X race issue (XEN-QI-11-issue, queued), the vPIC issue, and the mails XEN-U39-03 (held) and XEN-U39-05 (with a judge). When they go out, the README's 21 December entry, UPSTREAM-STATUS (rows of the vPIC report and the MSI-X race), folder 02 rank 8 and advisories 45 and 85 need a line each.
5. **Carried from the last refresh**: #11425 still needs an update test with qubes-vm-gui 4.3.22-1 from `current-testing`, and the QSB-132 packages and qubes-db 4.3.4 still have to reach `current`. The owed reply on QubesOS/qubes-core-admin#1047 (ben-grande, 19 December) is still unanswered in the snapshot of 09:48 UTC.

## Checks

| File | style-check, base to after (failures/warnings) | render `--check`, base to after (errors/warnings) |
|---|---|---|
| README.md | 0/4 to 0/4 | 0/12 to 0/12 |
| advisories/UPSTREAM-STATUS.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md | 2/0 to 2/0 | 0/0 to 0/0 |
| advisories/01-in-qubes-threat-model-qsb/README.md | 0/0 to 0/0 | 0/0 to 0/0 |
| advisories/02-outside-threat-model-worth-fixing/79-LOW-UPSTREAM-xen-422-fred-page-fault-address-leak.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/02-outside-threat-model-worth-fixing/77-LOW-xen-r43-lazy-fpu-avx-activity-between-qubes.md | 0/0 to 0/0 | 0/0 to 0/0 |
| advisories/02-outside-threat-model-worth-fixing/48-MEDIUM-linux-618-usbip-dma-flag-mismatch-pciback-aer-and-pv-frontends.md | 0/8 to 0/8 | 0/1 to 0/1 |
| advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md | 0/39 to 0/39 | 0/0 to 0/0 |
| advisories/02-outside-threat-model-worth-fixing/README.md | 0/0 to 0/0 | 0/12 to 0/12 |
| patches/verified/xen-qemu/README.md | 0/17 to 0/17 | 0/4 to 0/4 |

- style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Compared finding by finding with line numbers ignored, no page gains a FAIL or WARN. The two FAILs of 00a are its audit ID `M5-01` inside a verbatim trace (lines 110 and 138), exempt as before.
- New INFO [low] notes, each read against its rule: S3 "is planned" (the actor is the Xen team, and the clause reports the mail's question); S3 "wasn't tested" (the driver is the topic as subject); W3 "had no fix" (00a "What to do", plain wording). The WARNs my first draft added were fixed before the council: an 82-character unbreakable link in advisory 48's status table (now a reference link) and light-verb phrasings ("had no reply", "had an answer").
- Render check: two table rows that were already over the 400-character warning grew, the 37 row of the folder 02 index (677 to 744 characters) and the 11325 row of the xen-qemu patch README (458 to 461). Nothing else changed. I looked at every changed spot in close-ups at desktop width, light and dark, and at phone width, light and dark. Nothing scrolls sideways.
- The comment checker flagged `crop.py`. Its only flagged line is the shebang that selects the render venv's Python. The script comes from the previous refresh, changed only in its lane path, and isn't part of docs.patch.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, `docs.round1.patch` (9 files, 61 insertions, 26 deletions), with PLAN.md, NOTES.md and three close-ups | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 9 of 13 cuts taken. 4 rejected: rewrites of older text that isn't stale, or changes that would leave sibling rows inconsistent. All three reader questions led to edits: the README's upstream-status link now covers only the Xen reports; the ioreq row title on UPSTREAM-STATUS now says the HVM qube keeps the page; the folder 02 row of advisory 45 now says its MSI-X race is the one 85-MEDIUM showed live |
| 2 | prose, `docs.round2.patch` (10 files, 74 insertions, 33 deletions), adding #11437 and advisory 37, with the round-1 answers and three close-ups | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 11 of 11 cuts taken, 3 with a word kept from my text ("only", "has the same flaw in its source", "that proposal"). Reader: advisory 37's two table dates moved to 21 December after every row was re-checked; the #11435 row now says the #11325 patch doesn't fix it; one repeated sentence of the 00a history deleted |
| 3 | prose, `docs.round3.patch` (10 files, 76 insertions, 35 deletions), with the round-2 answers and three close-ups | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 2 of 10 cuts taken as written: docs.patch differs from the round-3 artifact only in those two lines, and each equals the line of `cut-docs.round3.patch` that the round-3 reader read. 8 rejected with reasons. No reader point led to an edit |

The answers are in `COUNCIL/DOCS-REFRESH-20261221-0954/round-{1,2,3}/RESPONSES.md` on the lab host, and copies are in this lane dir.

council.py runs each critic with `--no-model-fallback` and accepts an answer only when the transcript's models match the assigned one.

## Duplicates

This is a tracker docs refresh, not a PR, issue, comment or mail, so no judge-queue item was created. Two other docs lanes published in the window (DOCS-ADV67-RECHECK at 09:43 and DOCS-PROOF-QI4 at 09:54 UTC); this patch is based on their commits and touches neither of their files.

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, PLAN.md, NOTES.md, the page edits, the council answers and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), the session's PI_MODEL. All 121 assistant messages of the transcript up to 10:55 UTC ran on it, and no refusal fallback answered any turn. The writer gate moved the lane from Fable 5.2 to Opus 5.5 at start (family.note, 09:54:58Z) |
| Council rounds 1 to 3, cut and reader | GPT 6.3 Astra (`openai/gpt-6.3-astra`), chosen by council.py from outside the author's family |
| Checks | git, curl, the repository listings, style-check, render_md.py, crop.py, check_index.py, pytest and secret_scan.py; no model |

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch`, `BASE.txt`, `FILES.txt` | The change, its base commit and the ten changed files |
| `PLAN.md`, `NOTES.md` | The plan with options and the choice, and every source and fact with its check time |
| `renders/<page>/before/`, `renders/<page>/after/` | Full pages, desktop and phone, light and dark, with `manifest.json`. Screenshots stop at 16000 px, so the long pages need the close-ups |
| `renders/changed-spots/` | Close-ups of the 28 changed spots (168 files): before (desktop and phone, light), after (desktop and phone, light and dark) |
| `base-checks/`, `after-checks/` | style-check and render `--check` output per page |
| `council-round{1,2,3}.log`, `council-round{1,2,3}-RESPONSES.md`, `docs.round{1,2,3}.patch`, `shortstat-round*.txt` | The council runs, their answers and inputs; the answers are also in `COUNCIL/DOCS-REFRESH-20261221-0954/round-N/RESPONSES.md` |
| `crop.py`, `spots.json`, `work/` | The close-up tool, its spot list, the posted texts and the listings |
