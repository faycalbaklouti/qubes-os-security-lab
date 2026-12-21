# DOCS-REFRESH-20261221-0343: summary

Three real-world changes of the evening of 20 December 2026 left 14 user-facing tracker pages old or incomplete. A Xen recheck lane of this window also surfaced two verified omissions. `docs.patch` updates the 14 pages against the lab tracker's `main` `56a3124fb` (BASE.txt) and extends the README's "20 December 2026" entry. Nothing was pushed, posted or mailed.

1. **Fixes reached the R4.3 stable repository.** Between 23:03 and 23:27 UTC the R4.3 dom0 `current` repository got kernel 6.18.68-1 (23:11:07), kernel-latest 7.3.9-1 (23:19:00), kernel-612 6.12.122-1 (23:25:08) and Xen 4.19.6-9 (23:26:59), per the "uploaded to stable repository" comments on QubesOS/updates-status#7107, #7108, #7109 and #7112. These carry the fixes of QSB-129, QSB-130 and QSB-131 (and QSB-126), so a normal dom0 update now fixes ranks 3 and 10. Sentences on nine pages still said those fixes were only in the testing repositories, and several told users to enable `security-testing` for them. QSB-132's GUI daemon 4.3.21 and qubes-db 4.3.4 are still testing only (listings of about 03:50 UTC).
2. **marmarek commented on our fwupd/fwupd#11617 (`sec:low`) at 22:11:57 UTC**, 39 seconds after the snapshot the last refresh read. He showed `jcat-tool verify` accepting a jcat file with only hashes, wants "some standalone verification in front of" the fwupd daemon, and asked whether fwupd plans to support Heads updates itself.
3. **The Arch fix for #11425 reached `current-testing`.** marmarek applied besendorf's #282 to qubes-gui-agent-linux `release4.3` (`d315ac92`, committed 22:42 UTC) and tagged version 4.3.22 (`c96eb681`, 23:01 UTC). qubes-vm-gui 4.3.22-1 reached Arch `current-testing` at 23:28:45 UTC (updates-status#7117). Its `.PKGINFO` depends on X-ABI-VIDEODRV 28.0, XINPUT 26.0 and EXTENSION 11.0, exactly what Arch's xorg-server 26.1.0-4 (still Arch's newest) provides. Arch `current` still has only 4.3.21-1. No update was tested with 4.3.22-1.
4. **Two omissions surfaced by XEN-RECHECK-20261221**, both verified here. Upstream Xen fixed advisory 37's FEMMS crash on 9 December: Jan Beulich's `867580e` is on staging, `575fa8a` on stable-4.20 and `8d6db32` on stable-4.22, and stable-4.19 has no such commit (github.com/xen-project/xen, fetched 03:58 UTC). The Qubes XSA tracker marks XSA-549 (advisory 45) "No".

## Owed to maintainers (do these first)

- **QubesOS/qubes-core-admin#1047** (draft, `perf:low`): ben-grande's questions of 19 December are still unanswered. His comment of 13:44 UTC on 19 December is the last one in the snapshot of 03:28 UTC. It needs a lane with `"priority": "maintainer"` (carried from the last refresh).
- **fwupd/fwupd#11617**: marmarek's comment answers hughsie and asks the fwupd maintainers about Heads support. He asks us nothing directly, and hughsie hasn't answered our question of 21:40 UTC yet. The orchestrator should triage whether a short reply is owed. If hughsie answers, it needs a rework lane with `"priority": "maintainer"`.

## Publish

- Base: `56a3124fb` (03:25:07 UTC), the lab checkout's HEAD when the lane cloned it. At the end the lab HEAD was `63c2b1311` (04:43:07 UTC). Between the two only `work/`, `ops/` and the regenerated `docs/submissions.md` changed, none of the 14 files. `git apply --cached --check docs.patch` passes on both commits, using a temporary index.
- The push gate passes with the patch applied. `verification/maintainer-triage/check_index.py` prints "PASS: 89 linked issues (including log-only #9084), 7740 local review links present, GUI fix coverage truthful", and `pytest -q test_index.py` reports 14 passed. `secret_scan.py` prints "PASS: 28590 staged/outgoing paths scanned".
- The 56 added lines name no lab host, IP address, instance ID or internal lane name (regex scan of the `+` lines).
- A last check at 04:58 UTC found the stated repository states unchanged (GUI daemon 4.3.20, qubes-db 4.3.3 and Xen 4.19.6-9 in dom0 `current`; Arch `current` newest qubes-vm-gui 4.3.21-1) and no GitHub item involving the account updated since 04:10 UTC.
- No proof folder needs publishing, and this lane wrote none.
- `docs.patch`: 14 files changed, 56 insertions(+), 42 deletions(-), 64269 bytes, sha256 `57434eb6cb928c7277d3d4e0274276552838d254fa72ccdd269230386316c277` (same on the lab host).

## Files in the lane dir on aws

| File | What it is |
|---|---|
| `docs.patch`, `BASE.txt`, `FILES.txt` | The change, its base commit and the 14 changed files |
| `PLAN.md` | The problem, options A to D, the trade-offs, the choice (C) and the decision record after the council |
| `NOTES.md` | Every source of the window and every fact used, with its check time |
| `renders/<page>/before/`, `renders/<page>/after/` | Full pages: desktop-light and phone-light before, and desktop-light, phone-light and desktop-dark after, with `manifest.json`. Screenshots stop at 16000 px, so README, WORKAROUNDS and the folder 02 index need the close-ups |
| `renders/changed-spots/` | Close-ups of 32 spots (30 changed, and the two of advisory 45 that ended unchanged): before (desktop and phone, light) and after (desktop and phone, light and dark) |
| `base-checks/`, `after-checks/` | style-check and render `--check` output per page, before and after |
| `council-round{1,2,3}.log`, `docs.round{1,2,3}.patch`, `shortstat-*.txt` | The council runs and their inputs. The answers are in `COUNCIL/DOCS-REFRESH-20261221-0343/round-N/RESPONSES.md` on the lab host |
| `crop.py`, `spots.json`, `work/snapq*.py` | The close-up tool (the previous refresh's, with this lane's path), its spot list, and the snapshot queries |

## What changed

| Page | Change | Source |
|---|---|---|
| README.md | 1a step 2: since 20 December `current` has had all the fixes above except QSB-132 (Xen 4.19.6-9, GUI daemon 4.3.20, kernels 6.18.68-1, 7.3.9-1, 6.12.122-1); GUI daemon 4.3.21 still testing only on 21 December. Step 4: "Until 4.3.21 reaches `current`, only the testing repositories have it." 20 December entry: a new first paragraph on the stable uploads; the fwupd paragraph gains marmarek's comment; the #282 paragraph says it reached `release4.3` and 4.3.22-1 reached `current-testing` at 23:28 UTC, untested, and that templates on `current` still can't update | updates-status #7107-#7109, #7112, #7117; dom0 and Arch listings; gui-agent-linux git; snapshot |
| advisories/WORKAROUNDS.md | "Install the official updates first": the repository state of 20 and 21 December. QSB-129 row: "or newer in the same series"; kernels from 6.18.68, 7.3.9 and 6.12.122 on also fix the hash cache bug, and only the `xdp-headroom` loop stays open. §0A row XSA-547, §0E (4.19.6-9 and the three kernels reached `current`), §1 workaround: stable since 20 December. The §0E subheading becomes "Xen and kernel advisories without a Qubes bulletin", with its old anchor kept in an `<a id>`, because XSA-545 and XSA-547 now have a fix in stable kernels. §26 Undo and Permanent fix: 4.3.22-1 in `current-testing`, matching dependencies, untested, `current` still 4.3.21-1 | same; 0A's own "fixed in 6.18.68, 6.12.122 and 7.3.9 and newer" |
| advisories/UPSTREAM-STATUS.md | Opening: GitHub checked again on 21 December at 04:15 UTC. The fwupd row gains marmarek's comment. Fixed-upstream rows of `xen-blkback`, `xen-netback`, XSA-537, XSA-538 and XSA-552: stable since 20 December, with links to updates-status #7107, #7108 and #7109. No state or count changes | search `involves:faycalbaklouti updated:>=2026-12-20T21:50:00Z` at 04:14:54 UTC (11 items, all accounted for); updates-status |
| advisories/01-.../README.md | "Fix status is as of 21 December 2026"; rows 01 and 06: fixed kernels for all three series reached stable on 20 December; the 06 and 00c paragraphs: 6.18.68-1 and 4.19.6-9 reached stable | every other row re-checked: #1000, #198, #999 and #704 open (snapshot), 4.3.20 in `current`, 4.3.21 testing only, no Qubes package with the ioreq fix |
| advisories/01-.../00a-HIGH-...md | "What to do" and the status row: on 21 December no Xen advisory through XSA-552 covered this bug (xsa.json has 550 entries, newest XSA-552 of 15 December). Timeline: "20 December 2026: Xen 4.19.6-9 reached the stable repository of R4.3." | xenbits xsa.json 04:07 UTC; snapshot (#11325 open) |
| advisories/01-.../01-HIGH-...md, 06-MEDIUM-...md | "What to do": the newer kernels reached stable `current` on 20 December, so a normal dom0 update installs the fix (the 18 December testing-only paragraph and its `security-testing` command go). 06 also: "All three reached the stable current repository on 20 December 2026." | updates-status; listings |
| advisories/02-.../80-HIGH-UPSTREAM-...md, 81-HIGH-UPSTREAM-...md | Workaround: update dom0 and restart it, since 4.19.6-9 brought the fix to `current` on 20 December. The `security-testing` command stays as the fallback if `rpm -q xen-hypervisor` still shows a version below 4.19.6-8. Fix state: 4.19.6-9 reached `current` on 20 December (new link `[us7112]`). Model line: "The 21 December fix state by Claude Opus 5.5, reviewed by GPT 6.3 Astra." | updates-status#7112; qubes-vmm-xen `main` still at 8 December (so "No fix for R4.4 yet" holds) |
| advisories/02-.../README.md | Row 1: the fix came in 4.19.6-8, and 4.19.6-9 brought it to stable on 20 December. Model line: "GPT 6.3 Astra reviewed the fix states of 20 and 21 December." | same |
| advisories/02-.../45-MEDIUM-...md | "Qubes packages" row: the Qubes XSA tracker lists XSA-549 as not affecting Qubes OS security. The 16 December check dates stay | qubes-os.org/security/xsa (XSA-549 "No"); qubes-vmm-xen `release4.3` head is still 4.19.6-9 |
| advisories/02-.../37-MEDIUM-...md | One paragraph under the Upstream table: the FEMMS fix of 9 December on staging, backported to 4.20 and 4.22, not in 4.19 on 21 December | xen-project/xen fetch 03:58 UTC |
| advisories/04-.../08-LOW-fwupd-...md | Fix state: a new paragraph on marmarek's comment, with its link (`issuecomment-7895558828`) | snapshot 03:28 UTC |
| proofs/QubesOS__qubes-issues__11425-r43-still-fails/README.md | The lead is now past tense and dated. A note says #282 reached `release4.3` as 4.3.22 and 4.3.22-1 reached `current-testing` at 23:28 UTC, that the results predate the upload, and that no update was tested with it. The disclosure line names the note | gui-agent-linux git; updates-status#7117 |

## Not changed, with the reason

- SECURITY.md and advisories/README.md give only fixed versions or dated history ("then in `security-testing`").
- The folder 04 index: row 08 "Changes requested." is still true, and no row changed.
- README line 13 ("Issue and PR status checked 19 December 2026") and the rank rows state no repository state. The 16 to 19 December entries are dated records.
- Dated proof pages and records (QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541 "On 16 December ...", the R4.3 kernel XSA audit of 13 December, xen__staging-rfc-e2e "State on 18 Dec 2026", traces, docs/audits/*) are still true as written.
- docs/submissions.md (generated) and proofs/README.md.
- Advisory 45's "last checked" dates: nothing about XSA-549 packages changed in the window, and the round-1 reader showed that a 21 December date clashed with its "State on 17 December 2026" table.
- The rust-vmm#1 rebase (00:46 UTC, no code change): no page states the pull request's head or conflict state.
- The openQA bot edited its summary comment on qubes-mgmt-salt#50, qubes-gui-agent-linux#280, qubes-core-agent-linux#705 and qubes-core-admin-client#543 and #541 at 23:47 UTC (build 202612190520-devel). No page reports openQA results, and "openqa-pending" is still the label.
- #11310 and #11315, closed issues, gained `r4.3-host-stable` (23:18 and 23:24 UTC), the same kernel uploads as item 1.
- The XEN-11325 follow-up mail is queued (`items/XEN-11325-followup-mail.json`, 03:01 UTC) but not sent, so no page mentions it.
- The pre-existing style-check FAILs of 00a (audit ID `M5-01`, lines 110 and 138) and 06-MEDIUM (`M4-01`, `M4-03`, `M4-04`, lines 48-49) sit inside fenced code blocks: a verbatim trace in 00a, and a command block in 06 whose labels the page explains on line 40. Verbatim blocks are exempt.

## What I couldn't verify

- Whether qubes-vm-gui 4.3.22-1 actually lets an Arch template update and keeps the GUI working. Only the package metadata was checked, and the pages say so.
- Mailing-list archives and the audit's mail, which this lane can't read. UPSTREAM-STATUS keeps its list check of 18 December 05:57 UTC.
- The recheck reviewer's claim (XEN-RECHECK-20261221-rev, item 54) that XSA-545 fixes advisory 39's `xen-pciback` negative offsets. That is a content question, not a change of this window, and it is listed as a follow-up.

## Follow-ups

1. **The owed reply on QubesOS/qubes-core-admin#1047**, and the triage of marmarek's fwupd comment (above).
2. **#11425:** run the update test with qubes-vm-gui 4.3.22-1 from `current-testing` in an Arch template on bare metal, and comment on #11425 with the result. When 4.3.22-1 reaches `current`, WORKAROUNDS §26, the README and the proof page need an update.
3. **When QSB-132's GUI daemon 4.3.21 and qubes-db 4.3.4 reach `current`:** README 1a steps 2 and 4 and its intro line, the "Install the official updates first" section, WORKAROUNDS §18.2, folder 01 row 08, the UPSTREAM-STATUS row of #11351 and rank 11's row need an update.
4. **Advisory 39:** check item 54 of the recheck review (XSA-545 and `xen-pciback`).
5. **When the XEN-11325 follow-up mail goes out:** a line in the README, UPSTREAM-STATUS (High, Xen ioreq) and advisory 00a's timeline.
6. **UPSTREAM-STATUS opening:** its list of GitHub check times grows with each refresh, and every round-3 reader skimmed it. The page needs a rewrite beyond a refresh.
7. **Carried from earlier refreshes:** advisory 53's lead names only the container run; folder 02 row 1 doesn't name the bare-metal run; the Wyng row counts only tags; and we still wait for a published Arch template built with qubes-builder-archlinux#83, an sdwdate release newer than `29.7-1`, and a review of the reworked #1013.

## Checks

| File | style-check, base to after (failures/warnings) | render `--check`, base to after (errors/warnings) |
|---|---|---|
| README.md | 0/4 to 0/4 | 0/12 to 0/12 |
| advisories/WORKAROUNDS.md | 0/2 to 0/1 | 0/8 to 0/8 |
| advisories/UPSTREAM-STATUS.md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/01-.../README.md | 0/0 to 0/0 | 0/0 to 0/0 |
| advisories/01-.../00a-HIGH-...md | 2/0 to 2/0 (verbatim block) | 0/0 to 0/0 |
| advisories/01-.../01-HIGH-...md | 0/0 to 0/0 | 0/0 to 0/0 |
| advisories/01-.../06-MEDIUM-...md | 3/1 to 3/1 (code block) | 0/0 to 0/0 |
| advisories/02-.../80-HIGH-UPSTREAM-...md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/02-.../81-HIGH-UPSTREAM-...md | 0/1 to 0/1 | 0/0 to 0/0 |
| advisories/02-.../README.md | 0/0 to 0/0 | 0/12 to 0/12 |
| advisories/02-.../45-MEDIUM-...md | 0/40 to 0/40 | 0/0 to 0/0 |
| advisories/02-.../37-MEDIUM-...md | 0/39 to 0/39 | 0/0 to 0/0 |
| advisories/04-.../08-LOW-fwupd-...md | 0/0 to 0/0 | 0/0 to 0/0 |
| proofs/QubesOS__qubes-issues__11425-r43-still-fails/README.md | 0/1 to 0/1 | 0/2 to 0/2 |

- style-check ran with `--kind issue --repo faycalbaklouti/qubes-os-security-lab`. Compared finding by finding with line numbers ignored, no page gains a FAIL or WARN. WORKAROUNDS loses one W11 (the old "On 18 December" sentence). The WARNs my first draft added (S6 long sentences in the README, WORKAROUNDS, UPSTREAM-STATUS and 08, and W11 in WORKAROUNDS and 37) were fixed before the council.
- New INFO [low] notes, each read against its rule:
  - W3 "had all the fixes" (README, WORKAROUNDS) is plain wording.
  - W7 "It" (README, WORKAROUNDS) has as antecedent the repository named as subject just before.
  - S3 "was tested" (README, 11425 page) and "was backported" (37) keep the topic as subject; no actor is known or needed.
  - S2: "Removing the line once a fixed package is out" (WORKAROUNDS) is the existing sentence's subject. "Jan Beulich's commit `867580e` on Xen staging" (37) is the council's own wording. "marmarek, the Qubes OS project lead" (08) gives a reader of a community-project page his role; the Qubes team page lists him as "Project lead".
- The render check findings are unchanged, with only their line numbers shifted. I looked at every changed spot in the close-ups at desktop width, light and dark, and at phone width, light and dark. Nothing scrolls sideways.
- The comment checker flagged `crop.py`. The only flagged line is its shebang, which selects the render venv's Python; the script came unchanged from the previous refresh, apart from the lane path. It is not part of `docs.patch`.

## Council

| Round | Kind and artifact | Critic (actual model) | Result | Answers |
|---|---|---|---|---|
| 1 | prose, `docs.round1.patch` (14 files, 56 insertions, 42 deletions), with PLAN.md, NOTES.md and three close-ups | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 11 of 16 cuts taken. Four were rejected as rewrites of older text that isn't stale, and one was moot. All four reader questions led to edits: the README verify step, the WORKAROUNDS QSB-129 row, advisory 45's date clash (reverted) and the proof page's tense |
| 2 | prose, `docs.round2.patch` (same size), with the round-1 answers and three close-ups | GPT 6.3 Astra (cut and reader) | clean, 0 open reader points | 7 of 7 cuts taken. Three reader-skimmed "Until then ..." sentences were deleted, so round 3 ran on the final text |
| 3 | prose, `docs.round3.patch` (same size), with the round-2 answers and three close-ups | GPT 6.3 Astra (cut and reader) | **clean**, 0 open reader points | 6 of 6 cuts taken as written. council.py applies a cut to the first match only. Cuts 2, 3 and 5 name two places each ("both kernel advisories", "both index rows", "both XSA entries"), so docs.patch applies them to both. That is its only difference from `cut-docs.round3.patch` apart from the `index` lines |

council.py runs each critic with `--no-model-fallback` and accepts an answer only when the models in its transcript match the assigned one, so GPT 6.3 Astra answered all six runs.

## Duplicates

This is a tracker docs refresh, not a PR, issue, comment or mail, so no judge-queue item was created. No other docs lane ran in the window on either host (the newest other one, DOCS-REFRESH-20261220-2140, finished at 22:41 UTC on 20 December).

## Model record

| Step | Model |
|---|---|
| Change discovery, fact checks, PLAN.md, NOTES.md, the page edits, the council answers and this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), the session's PI_MODEL. All 164 assistant messages of the transcript up to 04:59 UTC ran on it, and no refusal fallback answered any turn. The writer gate moved the lane from Fable 5.2 to Opus 5.5 at start (family.note, 03:43:20Z) |
| Council rounds 1 to 3, cut and reader | GPT 6.3 Astra (`openai/gpt-6.3-astra`), chosen by council.py from outside the author's family. No refusal and no fallback model in any round |
| Checks | git, curl, the repository listings, style-check, render_md.py, crop.py, check_index.py, pytest and secret_scan.py; no model |
