# PLAN: description rewrite for QubesOS/qubes-manager#485

Item MARTA-485-READABLE. Writer: Claude Opus 5.5 (the writer gate fell back from Fable 5.2). Scope: the PR description only. The title, the commit 1ad8f72 (tree 8c730e3f) and the four plain trace folds stay as they are (brief).

## Problem

marmarta on this PR, 15 Dec 16:22 UTC: "please do not leave whole dissertations here. rewrite this in a human-readable way, ideally with an actual person." The body is 17,411 characters. Above the folds it has about 400 words in six paragraphs, a three-row table with lab qube names, two full-screen screenshots, and test narration in the visible text.

## Facts and where they go (V visible, T Testing fold, F trace folds kept, P proof page only, X drop)

- V: Qube Manager aborts when a qube operation finishes while the error message of another one is still open, for example when restarting several qubes and one fails to start.
- V: cause in one sentence: the message box runs a nested event loop, so `clear_threads()` runs again when the second thread finishes and finds the first thread still in the list.
- V: fix: remove the thread from the list before showing its message, as the issue itself proposes; Qube Settings has the same code and gets the same change.
- T: Qubes OS 4.3.2 in a virtual machine, scripted mouse and keyboard input in the XFCE session on dom0. Stock 4.3.25-1: the first error showed twice, then Qube Manager aborted after the second OK. RPM of 4.3.25 plus this commit: each error showed once and Qube Manager kept running.
- T: normal use: a single failing start, a normal start and shutdown, a rename in Qube Settings; the two new unit tests fail on `main` with the same `ValueError`.
- T: not tested: the libxl failure from the report (the starts here fail for lack of memory), and the nested call in Qube Settings (unit test only). Then the proof link.
- F: the four existing folds (before, after, regression, unit tests), byte for byte.
- P: the results table, both screenshots, package versions, KSM.
- X: the CI pipeline number (it is not on the proof page), the duplicate issue #11142, "applies cleanly to release4.3" (maintainers do backports), bare metal (the fold already says virtual machine), the separate credit sentence (replaced by "as the issue proposes"), the trailing "Full record" line (the link moves into the Testing fold).
- Trailer: `Fixes QubesOS/qubes-issues#10996`, the `Models used:` line (attribution record, the 15 Dec shape round, this council), `Written with AI assistance.` last.

## Options

A. A lead of four sentences built from the commit message. Then the bold Testing fold, with five sentences and the proof link. The four trace folds stay unchanged, and the table and screenshots stay only on the proof page.
B. As A, but keep the before/after screenshot pair inside the Testing fold (D2.6 lists screenshots there; AGENTS 6a asks for screenshots of user-visible behaviour).
C. As A, and also cut the trace folds to their decisive lines and rename the test qubes (the held lane's FACTS.md; PROSE-GUIDE section 8, item 1).

## Trade-offs

- A: the first screen drops to about 80 words, close to this repository's merged AI-assisted PRs (median 95; marmarta called #470, at 68 words, "perfectly concise"). Screenshots and logs are one click away on the proof page. A reviewer who wants to see the crash has to click.
- B: the screenshots show no visual change. One is a terminal with the traceback, which the before fold already has verbatim, and the other is Qube Manager still open. The after shot also shows unrelated lab qube names (`l1b-fw`, `j2-pdf`). They double the height of the opened fold without adding a fact the sentences lack.
- C: a smaller body, but outside the brief ("keep the existing plain trace folds below it unchanged"). It also changes verbatim traces that were matched line by line against the published logs, and it pre-empts a decision the user hasn't made yet.

## Maintainers' preference (evidence)

- marmarta on #485 (above); on #484, 10 Dec: "please do write as a person, the AI-written stuff is hard to read".
- marmarek, status room 15 Dec: "concise description what the change (is supposed to) do and why", testing "clearly separated (maybe even collapsed section?)", written for "maintainer of the package, not an intern".
- Repository guide (`qubes-code-quality/references/repos/qubes-manager.md`, section 6): merged PRs have a median of 12 visible words; merged AI-disclosed PRs have a median of 95. PROSE-GUIDE.md Appendix A cites #482 (merged, AI-assisted), which gives its testing as two before/after lines with no screenshots.
- So A: it is closest to what this repository merges and to what marmarta asked for.

## Choice

After round 1 (GPT 6.3 Astra; answers in council round-1/RESPONSES.md): option B. The lead is three sentences following the critic's wording (symptom and when, cause, fix with credit to the issue). The bold Testing fold has five sentences, each screenshot of the existing pair under the sentence it shows, and the proof link. The four trace folds stay as they are except for one edit, which keeps the body at 0 FAIL: the lab qube names become `<qube-a>`..`<qube-d>` placeholders (the folds already use `<lab-host>`), and the KSM part of one `##` label goes. This conflict with the brief's "unchanged" is flagged to the judge with the exact diff. Below the folds: `Fixes`, `Models used:`, `Written with AI assistance.`

Later rounds changed two parts of this (answers in round-2 and round-3 RESPONSES.md). The folds became decisive-line excerpts of the published logs, under the user's "Decisive lines only" rule written at 23:51 UTC. The lead became four sentences: the symptom and when, two short cause sentences, and the fix credited to the issue. The final body is the round-3 cut text with three D0 corrections (`cut-to-final.diff`).
