# DOCS-ADV-01-A2: 14 tracker pages rewritten and brought to 18 December 2026

`docs.patch` rewrites the nine reports and the README of `advisories/01-in-qubes-threat-model-qsb/`, and the three reports and the README of `advisories/03-community-vpn-guides-leaks/`. It replaces the held parts A to D of DOCS-ADV-01. It is made against tracker `main` at `7a81f7356b69` (BASE.txt), and it touches no other file: 14 files, +2921 -883, 563,318 bytes, sha256 `87601bbdc822b4171a7645c48af78cf31e08ddc0bd651aa142d1f59130130455`. It also applies to the lab tracker's HEAD `1b0e36825` of 08:32 UTC; none of the 14 pages changed between the two commits. All three council rounds are clean.

## Status: done

## How the pages were made

The starting point was the 14 held texts of DOCS-ADV-01 (`held/docs-held-A-D.patch`, base `2354e669`). They follow the plan of that lane's council round 1 and carry the fixes for all 8 points of its round 10. Between `2354e669` and `7a81f735`, `main` changed only 02-HIGH, 08-MEDIUM and the folder-01 README, with the upstream-status edits of 17 December (`bcc58ceb3`, `4a3c427e4`). Those edits were merged into the texts by hand. Then every status line was brought to 18 December from the sources below, and the prose was smoothed where it was choppy. PLAN.md gives the options and why this one was chosen.

Every page now opens with what breaks, who is affected and what was shown, with the four security grounds in the first paragraphs. "What to do" with the self-check follows, then an "at a glance" table and a "What was shown, and what was not" table that keeps live, assisted, sanitizer, model and source results apart. Mechanism, evidence, fix, history, the code-execution check and references come after that. Long traces sit in `<details>` folds whose summary says what they show. Tables have two or three columns and fit a 390 px phone screen. Internal finding IDs, lane names and lab qube names are gone from the prose; verbatim blocks keep theirs.

## What changed, page by page

| Page | Main changes against `main` |
|---|---|
| 00a-HIGH Xen `ioreq` | Lead with the grounds: a compromised stubdomain, its qube keeping a freed host page, live between `sys-usb` and `sys-net`, dom0 code execution only with a test helper in dom0. The later Xen packages as a three-row table (4.19.6-7 to -9 with their XSAs and QSB-126, -130, -131). The full attack as a six-step evidence table. Status of 18 December. |
| 01-HIGH dom0 `xen-blkback` | The QSB-129 packages first; repository state of 18 December; self-check below the mechanism; reclaim analysis as lists; fix in mainline, in Qubes and in this repository with a check table. |
| 02-HIGH popup border | Title names QSB-128. 4.3.20 in the stable repository since 16 December; the workaround for 08-MEDIUM kept until 4.3.21. Root cause with line numbers folded; upstream commits as a table. |
| 04-HIGH named disposable firewall | Workaround with its precondition, and the correction of the two stale block comments now above the block. The revision of #1000 after ben-grande's review of 16 December (`.rules`, no new live run). Trace 10 and the code locations folded. |
| 05-HIGH microphone detach | Both bare-metal series in the lead. The revision of #198 of 16 December with its bare-metal result, and the minimal fix named as the first version of the pull request. Container and sanitizer results as tables. |
| 05-MEDIUM expiring firewall rule | Net-qube and named-disposable precautions in "What to do". The split of #999 into three commits on 16 December, with the same tree. Patch prerequisites as a table. |
| 06-MEDIUM `xen-netback` | VM kernels from dom0 and distribution kernels; repository state of 18 December; the three defects, the mainline fixes and the XSA-546 branches as tables; long code lists folded. |
| 07-MEDIUM firewall tightening | The string comparison as a table. The revision of #704 of 16 December with its bare-metal result as a table, and what it covers only in unit tests. |
| 08-MEDIUM title bar and frame | Title names QSB-132. "What to do" starts with 4.3.21 and the restart of the user session; the self-check now starts with how to read the version. QSB-132's impact statement next to the tested sequence. Merged #193 (third version) with its bare-metal result; the series of this repository named as the first version. |
| folder-01 README | The one wide table split into a three-column ranked table (impact, how proven, verified fix, 18 December), a bulletin table with QSB-132, a section per report, a precedent table, a code-execution fold and a retracted table. 01-HIGH is now marked as helped by the lab. |
| VPN 01 four guides | Summary table; a question-and-answer table per guide; upstream state of the forum guide. |
| VPN 02 18 ranked guides | Overview table of all 18; evidence kinds kept apart; the fail-closed setup as steps; upstream state of the forum guides. |
| VPN 03 user-created VPN qube | The revision of #705 of 16 December with its bare-metal result; the narrow candidate with its test table and open work. |
| folder-03 README | Reports table in two columns, a subsection per report, the record of the #705 revision linked. |

## Facts corrected, with sources

All states were checked on 18 December 2026: `advisories/UPSTREAM-STATUS.md` (checked 05:57 UTC), `docs/submissions.md` (06:02 UTC), the GitHub snapshot (06:46 UTC), the queue's done notes, the proof records of the revised pull requests, the r4.3 dom0 index of yum.qubes-os.org (07:23 UTC), one anonymous GitHub API call for qubes-gui-daemon#193, and the texts of QSB-128, -129, -131 and -132 in qubes-secpack.

| Page | Old statement (on `main`, or in the held text of 15 December) | Now | Source |
|---|---|---|---|
| 02-HIGH | 4.3.20 "not yet in `current`"; the fix "checked by this repository only in `Xvfb`, not on a live `dom0`" (on `main`, below the status line of 17 December) | 4.3.20 reached the stable repository on 16 December (updates-status#7078); the live re-check of Trace 43 is in the "What was shown" table | status line of `main`; UPSTREAM-STATUS; index (current has 4.3.20-1) |
| 02-HIGH | keep the workaround for 08-MEDIUM, "which `4.3.20` does not fix" | keep it until 4.3.21 (QSB-132) is installed; 4.3.21 is only in the testing repositories | QSB-132; index |
| 08-MEDIUM | "No released `qubes-gui-daemon` package contains a fix yet"; no bulletin; #11351 open; #193 "open and in review"; `P: major` | QSB-132 of 17 December, fix in 4.3.21, testing only (updates-status#7116); #193 merged by marmarek on 17 December at 13:55 UTC; #11351 closed; raised to `P: critical` | QSB-132; GitHub API (`merged_at` 2026-12-17T13:55:01Z, head `cd07eadd039f`, 3 commits); submissions.md; UPSTREAM-STATUS |
| 08-MEDIUM | "The fix is commit 1/2 of the series ... filed upstream as #193" | the merged code is the third version (the override-redirect check, `handle_unmap()`, `XWithdrawWindow()`), tested on bare metal in the 193-r4 record; Trace 42 and Trace 52 tested the first version | records 193-r3 and 193-r4; API; Trace 52 (10 December) predates the first revision record (14 December) |
| 08-MEDIUM | (not stated) | QSB-132's impact statement assumes that the user minimizes the window; in the tests the qube's own messages did | QSB-132; the sequence on the page |
| 08-MEDIUM | "This repository does not record which models found, tested and patched this issue" | the 193-r4 record names them | 193-r4 record, model line |
| 00a-HIGH | advisory list checked on 15 December; 4.19.6-9 without a bulletin | checked on 18 December, still no advisory; 4.19.6-9 is QSB-131 of 15 December | UPSTREAM-STATUS; QSB-131 |
| 01-HIGH, 06-MEDIUM, folder-01 README | package state of 15 December | 18 December: the QSB-129 kernels and 6.18.68-1, 7.3.9-1, 6.12.122-1 still only in testing; the newest in stable are 6.18.64-1, 7.3.5-1 and 6.12.118-1 | index of 18 December (the same versions for the dom0 and VM kernel packages) |
| folder-01 README | 01-HIGH "Live, Trace 17" in the ranked table | "Live, Trace 17, with a test disk that the lab delayed" | the 01-HIGH page ("The live test had help from the lab", a 750 ms `dm-delay` test disk) |
| 04-HIGH, folder-01 README | #1000 open (15 December) | ben-grande reviewed it on 16 December; the revision (head `e8e2776588af`, two commits) compares `.rules`; by the source it decides as the form tested live on 14 December; no new live run | snapshot; done note RESUBMIT-V3-core-admin-PR-1000-rules; record 1000-r3 |
| 05-HIGH, folder-01 README | #198 "(head `be749abed847`)"; `01-...diff` "is the change of" #198 | revised on 16 December (head `cddf08544b6a`), a new commit that replaces the first version; on bare metal no audio after the detach reached the qube, and the stream closed within 30 ms; the minimal fix and its table labels name it as the first version | snapshot; done note RESUBMIT-V3-gui-daemon-PR-198-revision; record 198-revision |
| 05-MEDIUM | #999 "replaced by one smaller commit (head `31f2251218f7`)" as the current state | three commits since 16 December (head `641d76b6963e`) with the same tree as `31f22512`; the maintainer has not answered since 15 December | done note RESUBMIT-V3-core-admin-3-PR-999; record 999-commits; snapshot; UPSTREAM-STATUS |
| 07-MEDIUM | #704 open; its IPv6 link-local and virtual-DNS changes unit-tested only | revised on 16 December (head `bb68edc878d2`, three commits), also matches the ICMP type; bare-metal results with Fedora 44 and Debian 13 firewall qubes; for the revision, DNS rules, GRE and ESP, "unknown" protocols and IPv6 unit-tested only | done note RESUBMIT-V3-core-agent-linux-704; record 704-conntrack; UPSTREAM-STATUS ("no reaction yet") |
| VPN 03, folder-03 README | #705 open (15 December) | revised on 16 December (head `f63ea85cb44b`): NetworkManager hook and group 3; bare-metal results; part of the combined openQA run of 17 December | done note RESUBMIT-V3-core-agent-linux-2-PR-705; record 705-v3; snapshot (label `openqa-pending`, bot comment of 17 December 18:59 UTC) |
| VPN 01, VPN 02 | (not stated) | #35168 unchanged since July 2025, #3354 and #13749 since September 2023; courtesy notes drafted; the owner decided on 17 December to post them | UPSTREAM-STATUS, "Not rated: not reported yet" |
| folder-01 README | three bulletins; 02-HIGH "only in security-testing and current-testing"; no bulletin for 08-MEDIUM; XSA-552 without its bulletin | four bulletins with QSB-132; 02-HIGH stable since 16 December; QSB-131 named | as above |
| all 14 pages | model line | ends "GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text." | COUNCIL/DOCS-ADV-01 and -A to -D (valid critiques from all three on every part) and this lane's rounds |

## The 8 points of DOCS-ADV-01 round 10

All 8 are still fixed in the delivered text, checked by string search on the final pages:

| Page | Point | Text that fixes it |
|---|---|---|
| 02-HIGH | a qube's own `gui-override-redirect` wins over the default | "The qube's own setting `gui-override-redirect` decides first." |
| 04-HIGH | the restart scope | "When the qube starts after that, it silently allows all outbound traffic." and "A named disposable that keeps running across the restart was not tested." |
| 05-MEDIUM | saving rules a named disposable already lost | "If that happened, set the rules again instead of saving them." |
| 05-MEDIUM | `sys-firewall` in both command blocks | "... replace `sys-firewall` in them with the name that `qvm-prefs <vm> netvm` prints." |
| 05-HIGH | the analog microphone | "The bare-metal host used the PipeWire `Dummy Output` ..." |
| 07-MEDIUM | where to flush | "Flush them in the qube's net qube: `sys-firewall` by default, ..." |
| VPN 02 | checking the systemd unit | "Check the systemd unit as [section 8, step 3][wa8s3] says, ..." |
| VPN 02 | the `sys-dns` steps | a step 1 that removes the old redirect lines, the `tcpdump` check of section 21A |

## What I could not verify

- The closing dates of closed qubes-issues items (#11315 on 10 December, #11328 on 12 December and others) are kept as the pages give them. `docs/submissions.md` confirms that they are closed but lists only the last activity.
- Whether the `xside.c` of `qubes-gui-daemon` 4.3.21 is the same as the tree that the 193-r4 record tested (`04b30a80`). The pages say that QSB-132 names 4.3.21 as the fix and that the merged version was tested from RPMs built from the branch. They claim no test of the 4.3.21 package.
- The KSM state of Traces 17, 23, 33 and 34 is not recorded; the pages say so.
- Which model did which step of the third-pass findings: the ledger records only the pairing, and the model lines say so.
- The default vCPU count of `sys-whonix` is not in the audit's sources; 06-MEDIUM names it without a queue count.
- The view counts on VPN 01 have no date; VPN 02 dates its own (9 December 2026).
- The result of the combined openQA run of 17 December for #705 alone: the bot comment lists new failures of the combined run without assigning them to a pull request, so VPN 03 says only that #705 was part of it.
- The package states are those of the r4.3 index at 07:23 UTC on 18 December. Later moves, such as 4.3.21 or the QSB-129 kernels reaching stable, are not on the pages.

## Checks

| Check | Result |
|---|---|
| Verbatim blocks: every fenced block of the page on `main` is in the new page byte for byte (fence indentation normalised) | all present, 14 of 14 |
| Links of `main` kept | all kept, except the broken WORKAROUNDS anchor `...-30-sys-audio-policy-...` of the folder-01 README (now the working `...-30-sys-audiopolicy-...`) and the bare `../WORKAROUNDS.md` links of VPN 01 and VPN 02 (now links to sections 8 and 21A) |
| Numbers of `main` that are not in the new text | only audit IDs that left the prose (`QSTUB-01/03/05`, `H03-0x`, `H05A-02`, `M4-02/05`, `H12-03`), ISO dates now spelled out, superseded "checked 12 December" status dates and a model name in prose |
| `render_md.py --check` | 0 errors, 0 warnings on all 14 pages |
| Tables at 390 px | none scrolls sideways; only code blocks do |
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` | see below |
| `git apply --check` | applies to `7a81f735` and to the lab tracker's HEAD `1b0e36825` of 08:32 UTC |

Style-check FAILs, all of them outside the prose and not fixable without editing a verbatim block or renaming a file:

- 00a-HIGH lines 110 and 138: the audit ID `M5-01` in trace lines inside a verbatim block.
- 06-MEDIUM lines 48 and 49: `M4-01`, `M4-04` and `M4-03` in the comments of a verbatim command block. The sentence before the block says that those comments use the audit's labels.
- 08-MEDIUM lines 552 to 555: model names in the file names of four review files, in link-target definitions.
- VPN 01 line 101 and VPN 02 line 279: `fable-5` in the file name `verification/03-fable-5-2-adversarial-did-and-vpn-review.md`.

Style-check WARNs, each kept because the sentence lists names a reader needs exactly:

- 06-MEDIUM line 75 (W11): the three default net qubes by name.
- 07-MEDIUM line 32 (W11): the exact code that the self-check matches.
- 08-MEDIUM lines 448 and 501 (W11): the file names of the patch variants and of the harness.

Two round-2 cuts (VPN 02, VPN 03) had added W11 warnings and were reverted.

Screenshots looked at, with the folds closed: before and after of the folder-01 README (desktop light, phone light and dark), 02-HIGH (desktop and phone), 00a-HIGH (desktop), 08-MEDIUM (desktop light and dark, and the final phone render), VPN 02 (phone) and 04-HIGH (final desktop).

## Council

| Round | Critic | Cuts | Reader | Result |
|---|---|---|---|---|
| 1 | GPT 6.3 Astra (actual model `gpt-6.3-astra`) | 34: 24 applied, 3 applied with a change, 7 rejected | lead restated; 4 questions, 3 changes | clean |
| 2 | GPT 6.3 Astra | 25: 16 applied, 2 with a mechanical change, 5 rejected, 2 applied and reverted | lead restated; 5 questions, 2 notes moved above their blocks | clean |
| 3 | GPT 6.3 Astra | 14: 10 applied, 4 rejected | lead restated; 3 questions, no wording change; one skipped sentence deleted | clean |

Each round's prompt, critique, SUMMARY.md and RESPONSES.md are in `../COUNCIL/DOCS-ADV-01-A2/round-1` to `round-3`, and the answers are also here as `RESPONSES-round-1.md` to `-3.md`. Round 3 is the last round; no author wording was added after it, so `docs.patch` differs from its cut text only by the rejected cuts and one reader-flagged deletion. Context given to the critics: `CONTEXT.md`, `PLAN.md`, the previous round's answers and three screenshots.

## Follow-up, out of scope here

The command blocks of two pages keep stale comments, because this lane keeps every command and trace block byte for byte. In 04-HIGH, the workaround example has "Or copy its template's firewall.xml directly ..." with no command under it, and "Verify firewall.xml now exists and survives a reload:" over two commands that don't restart `qubesd`. In 08-MEDIUM, the "What to do" block has "(a full restart was not tested)" and "not tested live", and the "Am I affected?" block has "no released version has a fix (checked 8 December 2026)". The prose before each block now corrects them. The reader of every council round asked why the comments stay. A later lane that may edit command blocks should update them; WORKAROUNDS.md doesn't carry these comments.

## Models: who wrote what

| Step | Model |
|---|---|
| The page texts this rewrite starts from | the held texts of DOCS-ADV-01: Claude Fable 5.2, with edits by Claude Fable 5.1 and Claude Opus 5.5 (that lane's SUMMARY.md) |
| Merge of the edits of 17 December, the updates to 18 December, new and smoothed passages, PLAN.md and CONTEXT.md, the answers to the council, the checks and renders, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`): every assistant message of this session's transcript; the writer gate chose Opus because Fable 5.2 was unavailable at the start (`family.note`) |
| Cut pass and reader test, rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`); its applied shortenings are listed in the RESPONSES files |
| Earlier reviews of these pages | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5 in DOCS-ADV-01 rounds 1 to 10 |

No Gemini model wrote text. A memory reflection run of this session (`reflection-run-2`) wrote only a memory note in its own worktree and did no lane work; `git status` of the clone showed only the 14 pages. The model lines on the pages ("Text by Claude Fable 5.2, with edits by ... Claude Opus 5.5 ... GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon reviewed the text.") match this table.

## Deliverables in this folder

| File | What it is |
|---|---|
| `docs.patch` | `git diff` of the 14 pages against BASE.txt |
| `BASE.txt`, `FILES.txt` | the base commit; the 14 changed paths |
| `renders/<page>/` | `before-desktop-light.png` (the page on `main`), `after-desktop-light.png` and `after-phone-light.png` (390 px), rendered with `render_md.py` from the final tree |
| `RESPONSES-round-1.md` to `-3.md` | the answer to every cut and reader point of each round |
| `PLAN.md`, `CONTEXT.md` | the plan with its options, and the fact sheet given to the critics |
| `NOTES.md` | lane notes |

## Notes for the publisher

- Apply `docs.patch` to `7a81f735` or to any later commit where the 14 pages are unchanged (`git diff --stat 7a81f735 <commit> -- $(cat FILES.txt)` is empty, as it was at `1b0e36825`). It touches only the 14 pages.
- Clone or fetch with `GIT_LFS_SKIP_SMUDGE=1`. A `git worktree add` in a clone without it started to download the LFS objects (921 MB) before it was stopped.
- The renders of 08-MEDIUM show its three embedded trace screenshots from copies of the lab checkout's LFS files; those files are not part of the patch.
- If the WORKAROUNDS rewrite lands first, run `render_md.py --check` on these pages again: they link sections 4, 8 (steps 2 and 3), 18.2, 18.4, 21A, 21B and 24 of WORKAROUNDS.md.
