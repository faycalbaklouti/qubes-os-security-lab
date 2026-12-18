# qubes-core-qrexec#256: a refused call after a killed policy handler, and the ident in the unmatched-connect log line

On bare-metal Qubes OS 4.3.2, a qrexec call that waited for the user's confirmation got no answer when its policy handler was killed. With the stock 4.3.15 daemon the caller was still waiting when `timeout 60` ended it. With the pull request the caller got `Request refused` after 2 seconds. For a `MSG_SERVICE_CONNECT` whose ident matches no pending call, the stock daemon logged an empty ident, and the PR daemon logged the ident it received.

[QubesOS/qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256), revision of 16 Dec 2026, fixes these two bugs in `qrexec-daemon`:

- [QubesOS/qubes-issues#11399](https://github.com/QubesOS/qubes-issues/issues/11399): when the process the daemon forks to get a call's policy decision is killed by a signal, the calling qube gets no answer.
- [QubesOS/qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331): for a `MSG_SERVICE_CONNECT` whose ident matches no pending call, the error line names the wrong ident (usually an empty one).

Both need something in dom0, so neither is a security issue. The PR is open on 18 December 2026, and its description links this page as its test.

## What was tested

- Base: `main` at `af105736`.
- PR: 4 signed commits, head `d5d078f1`, tree `561e65a3fab7a62049d6cac4690373265d8ca408`.
- Tested commits: the same 4 commits before signing, head `a4bc35d6`, with the same tree.
- dom0 test build: the same 4 commits cherry-picked on `v4.3.15` (`205db68a`). The daemon change is identical (same `git patch-id`).
- Reverted build: the dom0 test build with both fixes reverted.

## Results on Qubes OS 4.3.2

Each of three throwaway qubes started with a different daemon build installed and ran that build throughout its lifetime. In the run log, the qube ending in `-s` runs the official 4.3.15 RPM, `-p` the PR and `-r` the build with both fixes reverted. The log also prints the hash of each running daemon next to the binary in each RPM. The GuiVM's ask service only sleeps, so an `ask` call stays pending without a dialog on screen.

Stock and the build with both fixes reverted gave the same results, so they share a column.

| Case | Stock 4.3.15, and fixes reverted | PR |
|---|---|---|
| A: handler of a call waiting at `ask` killed with SIGKILL | **still waiting at 60 s** | refused after 2 s |
| B: handler of an already allowed dom0 call killed | nothing logged | logs that the answer was already sent |
| C: connect message with an unknown ident | **empty ident logged** | the received ident logged |
| Allowed call before and after | works | works |
| Call with no policy | refused | refused |
| Daemon at the end | alive | alive |

Case C uses `MSG_SERVICE_CONNECT`. Run log excerpts:

- A, stock and reverted: `caller exit=124 after 60 s`, still waiting when `timeout 60` ended it. PR: `caller exit=126 after 2 s`, with `Request refused`.
- B, PR: `exited with code 137, but the response (allow) was already sent`. All three builds logged `caller exit=255`.
- C, with the ident `RV3UNMATCHED`: stock and reverted log `Connection with ident  not requested or already handled`, the PR logs `Connection with ident RV3UNMATCHED not requested or already handled`.
- Allowed call: `ok exit=0` on all three builds. Call with no policy: `Request refused exit=126` on all three.

The script kills every child of the qube's daemon. In case A that included a second child whose call had already been allowed (`SOCKET12` in the PR's log). The PR daemon logged the "already sent" line for it and sent nothing.

Raw logs: the full run is in [e2e/run.log](e2e/run.log). The package swaps, with the signature check of the official RPMs and a clean `rpm -V` after each swap, are in [e2e/swap.log](e2e/swap.log). The scripts are in [e2e/](e2e/) and the package hashes in [rpms.sha256](rpms.sha256).

## Unit tests

The tests ran in a Fedora 41 container with the socket vchan library. They used the commands the repository's CI runs: the test suite, the suite under ASan and UBSan, the vim and fuzz tests, and black and pylint. The four commits are:

1. `daemon: refuse a call whose policy handler was killed`
2. `tests: check refusal after the policy handler is killed`
3. `daemon: log the ident of an unexpected service connection`
4. `tests: check the ident logged for an unexpected connection`

| Commit | Suite | Under ASan/UBSan |
|---|---|---|
| 1 | 404 passed | 404 passed |
| 2 | 405 passed | 405 passed |
| 3 | 405 passed | 405 passed |
| 4 | 405 passed | 405 passed |

black and pylint passed on all four commits. On commit 4 the vim and fuzz tests passed too.

Each new test, run alone:

- `test_trigger_service_handler_killed` fails on `main` plus the test, with `TimeoutError: timed out` after 10 s. It passes in 0.36 s with the PR and times out again with `TimeoutError` after the revert.
- `test_client_service_connect_unexpected` fails on `main` plus the test, because the log has an empty ident. It passes with the PR and fails again with an empty ident after the revert.

Logs: [unit-tests/](unit-tests/) and [unit-tests/ci-summary.txt](unit-tests/ci-summary.txt).

## How the packages were built

The build script in [build/](build/) archives the tested commit and builds the RPMs from the repository's own spec files. It runs in a Fedora 41 container that takes build dependencies from the signed Qubes R4.3 `current` repository. The dist tag names each build (`.fc41.rv3pr256` and `.fc41.rv3rev256`). The dom0 packages were installed without scriptlets, which only restart dom0's shared policy daemon. The official signed 4.3.15 RPMs were put back right after each qube started.

## Environment

Bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and dom0 kernel 6.18.64, on 16 December 2026. KSM was off (`KSM run=0` in the run log), and the test measures pass or fail, not a timing or memory figure.

## Not covered

- A real confirmation dialog left open.
- The read past the end of the pending-call table, which needs 256 pending calls. Dom0's grant limit stops pending `ask` calls at about 30: in the [run of 12 Dec](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/traces/04-before-and-after-unmatched-msg-service-c.txt), 256 calls were started and only 22 stayed pending. The second fix removes that read because the log line no longer indexes the table.

<!-- models: QubesOS/qubes-core-qrexec#256 -->
## Models used for each step of QubesOS/qubes-core-qrexec#256

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Neon (fourth-pass hunt lanes, 2 Dec; RESUBMIT-ATTRIB/attribution.json) |
| verification | Claude Opus 5.5 (L3-e2e-ipc, 12 Dec; attribution.json), Gemini 4 Neon (fourth-pass hostile verifiers, 2 Dec; attribution.json), Claude Opus 5.5 (this lane RESUBMIT-V3-core-qrexec, 16 Dec: unit-test arms, per-commit CI and the Qubes OS 4.3.2 dom0 run; transcript /srv/lanes/RESUBMIT-V3-core-qrexec/out.jsonl, 94 of 94 assistant messages anthropic/claude-opus-5-5), Claude Opus 5.5 (this lane, resume of 16 Dec 08:05 UTC: ASan/UBSan suite on commits 1 to 3; transcript /srv/lanes/RESUBMIT-V3-core-qrexec/out.jsonl) |
| code | Claude Opus 5.5 (this lane RESUBMIT-V3-core-qrexec, every changed line written on 16 Dec; replaces the Gemini 4 Carbon patch of the old head; transcript /srv/lanes/RESUBMIT-V3-core-qrexec/out.jsonl) |
| review | Claude Opus 5.5 (CJ-256, 12 Dec, earlier body review; attribution.json), GPT 6.3 Astra (council plan round 1, shape rounds 2 and 3 of RESUBMIT-V3-core-qrexec-PR-256; prose rounds 1 and 2 of RESUBMIT-V3-core-qrexec-PR-256-body, cut and reader, body and title; text plan round 1 of RESUBMIT-V3-core-qrexec-PR-256-body-plan) |
| text | Claude Fable 5.1 (prose_writer.py, first PR body), Claude Opus 5.5 (prose_writer.py, revision of sentence 1 to 2 and the new title for pre-judge hold 2; the writer gate answered on Opus 5.5), cuts by GPT 6.3 Astra (prose rounds 1 and 2), disclosure sentence, commit messages, text plan and proof README by Claude Opus 5.5 (this lane) |
| kind judgement | Claude Opus 5.5 (this lane: [bug:low] kept, both bugs need a dom0 process); GPT 6.3 Astra agreed in council round 1 |
<!-- /models: QubesOS/qubes-core-qrexec#256 -->

Models used: tests by Claude Opus 5.5, page text by Claude Opus 5.5, text review by GPT 6.3 Astra.

Written with AI assistance: AI models ran these tests and wrote this page, with nothing checked by hand.
