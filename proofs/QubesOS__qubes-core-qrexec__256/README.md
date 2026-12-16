# qrexec-daemon: refused call after a killed policy handler, and the ident in the unmatched-connect log line

Proof for [QubesOS/qubes-core-qrexec#256](https://github.com/QubesOS/qubes-core-qrexec/pull/256), revision of 16 Dec 2026. It fixes two bugs in `qrexec-daemon`:

- [QubesOS/qubes-issues#11399](https://github.com/QubesOS/qubes-issues/issues/11399): when the process the daemon forks to get a call's policy decision is killed by a signal, the calling qube gets no answer.
- [QubesOS/qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331): for a `MSG_SERVICE_CONNECT` whose ident matches no pending call, the error line names the wrong ident (usually an empty one).

Both need something in dom0, so neither is a security issue.

## What was tested

| Branch | Commits | Tree |
|---|---|---|
| `main` (base) | `af105736` | |
| PR (pushed) | 4 commits, head `a4bc35d6` | `561e65a3fab7a62049d6cac4690373265d8ca408` |
| dom0 test build | the same 4 commits cherry-picked on `v4.3.15` (`205db68a`) | daemon change identical (same `git patch-id`) |
| reverted build | the dom0 test build with both fixes reverted | |

## Results on Qubes OS 4.3.2

The machine ran bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and dom0 kernel 6.18.64. Three throwaway qubes were used, one per daemon build. Each was started while its build was installed, so its daemon ran that build for the qube's whole life. In the run log, the qube ending in `-s` runs the official 4.3.15 RPM, `-p` the PR and `-r` the build with both fixes reverted. The log also prints the hash of each running daemon next to the binary in each RPM. The GuiVM's ask service only sleeps, so an `ask` call stays pending without a dialog on screen.

| Case | Stock 4.3.15 | PR | Fixes reverted |
|---|---|---|---|
| Handler of a call waiting at `ask` killed with SIGKILL | `caller exit=124 after 60 s` (still waiting when `timeout 60` ended it) | `caller exit=126 after 2 s`, `Request refused` | `caller exit=124 after 60 s` |
| Handler of an already allowed call killed | nothing logged | `exited with code 137, but the response (allow) was already sent` | nothing logged |
| `MSG_SERVICE_CONNECT` with ident `RV3UNMATCHED` | `Connection with ident  not requested or already handled` | `Connection with ident RV3UNMATCHED not requested or already handled` | `Connection with ident  not requested or already handled` |
| Allowed call before and after | `ok exit=0` | `ok exit=0` | `ok exit=0` |
| Call with no policy | `Request refused exit=126` | `Request refused exit=126` | `Request refused exit=126` |
| Daemon at the end | alive | alive | alive |

The script kills every child of the qube's daemon. In case A that included a second child whose call had already been allowed (`SOCKET12` in the PR's log). The PR daemon logged the "already sent" line for it and sent nothing.

Two things were not tested. One is a real confirmation dialog left open. The other is the read past the end of the pending-call table, which needs 256 pending calls. Dom0's grant limit stops pending `ask` calls at about 30: in the [run of 12 Dec](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/8d7f70736332e801560d76c60da0e96a92df698a/proofs/QubesOS__qubes-core-qrexec__256/traces/04-before-and-after-unmatched-msg-service-c.txt), 256 calls were started and only 22 stayed pending. The second fix removes that read because the log line no longer indexes the table.

The full run is in [e2e/run.log](e2e/run.log). The package swaps, with the signature check of the official RPMs and a clean `rpm -V` after each swap, are in [e2e/swap.log](e2e/swap.log). The scripts are in [e2e/](e2e/) and the package hashes in [rpms.sha256](rpms.sha256).

## Unit tests

The tests ran in a Fedora 41 container with the socket vchan library. They used the commands the repository's CI runs: the test suite, the suite under ASan and UBSan, the vim and fuzz tests, and black and pylint.

| Commit | Suite | Suite under ASan/UBSan | Lint |
|---|---|---|---|
| 1 `daemon: refuse a call whose policy handler was killed` | 404 passed | 404 passed | black and pylint pass |
| 2 `tests: check refusal after the policy handler is killed` | 405 passed | 405 passed | pass |
| 3 `daemon: log the ident of an unexpected service connection` | 405 passed | 405 passed | pass |
| 4 `tests: check the ident logged for an unexpected connection` | 405 passed | 405 passed | pass |
| 4, vim and fuzz tests | pass | | |

Each new test, run alone:

| Test | `main` plus the test | PR | fix reverted |
|---|---|---|---|
| `test_trigger_service_handler_killed` | fails (`TimeoutError: timed out` after 10 s) | passes in 0.36 s | fails (`TimeoutError`) |
| `test_client_service_connect_unexpected` | fails (log has an empty ident) | passes | fails (empty ident) |

Logs: [unit-tests/](unit-tests/) and [unit-tests/ci-summary.txt](unit-tests/ci-summary.txt).

## How the packages were built

The build script in [build/](build/) archives the tested commit and builds the RPMs from the repository's own spec files. It runs in a Fedora 41 container that takes build dependencies from the signed Qubes R4.3 `current` repository. The dist tag names each build (`.fc41.rv3pr256` and `.fc41.rv3rev256`). The dom0 packages were installed without scriptlets, which only restart dom0's shared policy daemon. The official signed 4.3.15 RPMs were put back right after each qube started.

Written with AI assistance: AI models ran these tests and wrote this page, with nothing checked by hand.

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
