# RESUBMIT-V3-core-qrexec: summary

Lane model: Claude Opus 5.5 (anthropic/claude-opus-5-5, all 94 assistant messages of this session's transcript). The PR body was written by Claude Fable 5.1 through prose_writer.py.

| PR | keep or rewrite | commits | diff vs main before -> after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256) | rewrite (kind `pr-revision`) | 1 -> 4 (fix #11399, its test, fix #11331, its test) | 3 files, +204 -25 -> 2 files, +42 -8 | each commit: suite (404/405 passed), suite under ASan/UBSan (404/405 passed) and black/pylint pass; head: vim, fuzz; both new tests fail on main and with the fix reverted, pass with the fix; Qubes OS 4.3.2 dom0 run of stock, PR and reverted daemons | proof-for-publish/QubesOS__qubes-core-qrexec__256/ | JUDGE-QUEUE/items/RESUBMIT-V3-core-qrexec-PR-256.json |

## PR-256

- Decision: PR-256/DECISION.md. The old patch was Gemini-written and did far more than the two bugs need, so it was rewritten in this lane. The earlier rework (RESUBMIT-CODE-core-qrexec-w2) was not reused: it has no transcript on aws2, and it dropped #11331, which the queued issue edits still name as fixed by #256.
- Final tree `561e65a3fab7a62049d6cac4690373265d8ca408`, head `a4bc35d605f0a677bef0163e7b30d34852b0d914` (unsigned; the judge signs), branch `fix/qrexec-daemon-policy-pending`, base `main` `af105736`.
- Council: plan round 1 blocking (3 points, answered: 1 rejected with the evidence of qrexec #164 and #138, 1 rejected with reason, 1 fixed); shape round 2 shrink (duplicate policy-program write in the test, fixed: +45 -8 -> +42 -8); shape round 3 ship; body prose round 1 clean (11 cuts taken). All rounds by GPT 6.3 Astra; RESPONSES.md in each round.
- End to end: bare-metal Qubes OS 4.3.2 (perf2bm, KSM run=0), the four commits on v4.3.15 as the dom0 RPM next to the official 4.3.15 daemon and a fixes-reverted build. Stock and reverted: caller still waiting at 60 s, empty ident logged; PR: `Request refused` after 2 s, ident `RV3UNMATCHED` logged; normal allowed and denied calls the same on all three. Throwaway qubes removed, official RPMs back, `rpm -V` clean (SWAP.log END line 05:02:37Z). An earlier attempt on perf3bm waited on another lane's host lock and was stopped before any package swap; its qubes were removed (SWAP.log 04:57:16Z).
- Untested: a real confirmation dialog left open; the read past the array with 256 pending calls.

## Pre-judge hold 1 (answered 16 Dec 08:13 UTC)

- Hold: the body says each commit passes the unit tests including ASan/UBSan, but the proof page showed ASan on the head only.
- Answer: ran `USE_ASAN=1 xvfb-run ./run-tests` (build flags `-fsanitize=address,undefined`) on commits 1 to 3 in the same image: 404, 405, 405 passed, no sanitizer report. Commit 4 is the existing head run (405 passed). Added `unit-tests/c1-asan.log` to `c3-asan.log`, an asan line per commit in `unit-tests/ci-summary.txt`, and a per-commit ASan/UBSan column in the proof README. Body, title, code, commits and bundle unchanged, so no new council round.
- For the publisher: the proof folder changed after tracker commit 135db2a, so it needs republishing, and the body's proof link must move to the new commit (written in the item notes).
- README style check: 0 failures, 1 warning (`identifier_density` line 21, answered below).

## Style check, one sentence per WARN

- shape `old-tests` (4 lines removed from existing test files): the signatures of `start_daemon()`, `start_daemon_with_agent()` and the call in `test_client_service_connect_unexpected()` gain an optional `stderr` argument, the way `TestClient.start_client()` has it; no test logic was removed.
- body `long_sentence` line 1: the council's cut text, taken unchanged.
- body `long_sentence` disclosure line: the required one-sentence disclosure.
- proof README `identifier_density` line 21: the `-s`, `-p`, `-r` suffixes map the qube names in the run log to the three daemon builds.
- commit messages: 0 failures, 0 warnings.

## Model record

| Step | Model | Source |
|---|---|---|
| finding | Gemini 4 Neon | RESUBMIT-ATTRIB/attribution.json (hunt lanes, 2 Dec) |
| verification | Claude Opus 5.5 (L3-e2e-ipc, 12 Dec), Gemini 4 Neon (2 Dec); Claude Opus 5.5 (this lane, 16 Dec) | attribution.json; this transcript |
| code | Claude Opus 5.5 (this lane) | this transcript |
| review | Claude Opus 5.5 (CJ-256, 12 Dec); GPT 6.3 Astra (all council rounds of this lane) | attribution.json; council SUMMARY.md files |
| text | Claude Fable 5.1 (body, prose_writer.py), GPT 6.3 Astra (cuts), Claude Opus 5.5 (disclosure, commit messages, proof README) | prose_writer output line; council; this transcript |
| kind judgement | Claude Opus 5.5 ([bug:low] kept), GPT 6.3 Astra agreed | council round 1 |

## Not done here

- GitHub API quota was used up, so the three example bodies came from RESUBMIT-V3-core-qrexec-2/examples (qrexec #242, #230, #220, all merged maintainer PRs).
- Tracker note (not a submission): `connect_daemon_socket()` logs `waitpid: No child processes` when `qrexec-policy-exec` is killed by a signal; the call is still refused. Cosmetic, no user report.

## Pre-judge hold 2 (answered 16 Dec 10:11 UTC)

- Hold: sentence 1 named `policy_pending`; the Fixes lines sat above the folds; the title named `policy_pending` too.
- Text plan: PR-256/holdfix-2/PLAN.md. Council round 1 of RESUBMIT-V3-core-qrexec-PR-256-body-plan (GPT 6.3 Astra) had 4 blocking points. I accepted 2: the bug-1 cause sentence now carries the slot left in use, and the title uses the critic's wording. I rejected extra trace folds, because of the 15 Dec "decisive lines only" standard and the pre-judge's pass of the folds. On the fact source I agreed in part: the facts come from FACTS.md, and the body keeps the checked proof link instead of PROOF_URL. All 10 points are answered in its RESPONSES.md.
- Revision: prose_writer.py ran on Claude Opus 5.5 (the writer gate answered there) and wrote the bug-1 paragraph, the backticks in paragraph 2, the Fixes lines below the folds and the new title.
- Body round 2 (cut-only with reader, body and title.txt): clean, with 7 body cuts and 0 title cuts, all taken. No fact was restored and no words were changed after the cut. PR-256/body.md and PR-256/title.txt are byte for byte that round's cut-body.md and cut-title.txt.
- New title: `daemon: free slots for killed policy handlers and log unmatched idents [bug:low]`. The item now has title_file, and push.md says the title changes.
- Code, commits, bundle and tree 561e65a3 are unchanged, so no new shape round was needed. The proof link stays at 0f1c6ba9.
- style-check pr-body: 0 failures and 1 WARN. The WARN is `long_sentence` on the disclosure line, which is the required one-sentence disclosure. The INFO on "It" in line 1: its antecedent, "The daemon", is the subject of the previous sentence.

| Step (hold 2) | Model |
|---|---|
| text plan, responses, item update | Claude Opus 5.5 (this lane) |
| plan critique, cuts, reader | GPT 6.3 Astra |
| body revision and title | Claude Opus 5.5 (prose_writer.py) |
