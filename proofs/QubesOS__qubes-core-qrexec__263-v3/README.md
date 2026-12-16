# QubesOS/qubes-core-qrexec#263: the fix and its tests in separate commits

The pull request fixes QubesOS/qubes-issues#10914. Its change is now two commits with the same final tree as before, `ce404c673990757b8aa7b1de00735face6451a8a`:

1. `policy: pass the resolved target to the RemoteVM transport`: one changed line in `qrexec/policy/parser.py`.
2. `tests: cover RemoteVM prompt selection and UUID redirects`: two tests in `qrexec/tests/policy/parser.py`.

This page records the checks of the two commits. The end-to-end runs on Qubes OS 4.3.2 tested this tree's change on 14 December 2026. Their full record, with every log, the screenshots and a rerun kit, is the [record of 14 December](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d0b48fd4eaa07689507fd4e13ba5b97eb7407169/proofs/QubesOS__qubes-core-qrexec__263/README.md). The two tables below are copied from it.

## End-to-end result (14 December)

A qube calls `qvm-copy-to-vm rvtest-vault-remote /home/user/note.txt`. The stock `ask` rule for file copies opens the dom0 prompt, and `rvtest-drop-remote` is typed there. In all three runs the policy daemon logs `allowed to rvtest-drop-remote`.

| Run | dom0 packages | The relay qube is called with | The file lands in |
|---|---|---|---|
| 1 | official `qubes-core-qrexec` 4.3.15-1.fc41 | `test.Relay+rvtest-vault-remote+qubes.Filecopy+` | `rvtest-vault` |
| 2 | 4.3.15-1 built with the change | `test.Relay+rvtest-drop-remote+qubes.Filecopy+` | `rvtest-drop` |
| 3 | official packages installed again | `test.Relay+rvtest-vault-remote+qubes.Filecopy+` | `rvtest-vault` |

| Case | Official 4.3.15-1 | With the change |
|---|---|---|
| `qvm-copy /home/user/note.txt`, `rvtest-drop-remote` picked in the prompt (the issue) | relay called with `@default`, "Request refused" | file lands in `rvtest-drop` |
| `allow target=rvtest-drop-remote`, the caller names `rvtest-vault-remote` | runs in `rvtest-vault` | runs in `rvtest-drop` |
| `allow target=uuid:...` of `rvtest-drop-remote`, the caller names `rvtest-vault-remote` | runs in `rvtest-vault` | runs in `rvtest-drop` |
| The caller gives `rvtest-vault-remote` by its UUID | relay called with `uuid:...`, "Request refused" | runs in `rvtest-vault` |

Twelve other cases gave the same result before and after: calls between local qubes (allow, deny, redirect, prompt), to dom0, to `@dispvm` and `@dispvm:<name>`, direct and relayed RemoteVM calls, and file copies. Their list is in the 14 December record, section "Must keep working".

The live runs used the same one-line change on `v4.3.15`, because the test machine runs Qubes OS 4.3.2. On `release4.3` the changed expression sits inside the list of answer lines, so the commit doesn't cherry-pick there without an edit. One system played both the calling and the remote side.

## Checks of the two commits (16 December)

All checks ran in a Fedora 41 container with the CI's package list and `qubes-core-vchan-socket` at `e1da6dac`. Lint ran the way the shared `.lint` job runs it: `fedora:latest`, black and pylint from Fedora, and the astroid patches of the CI.

| Tree | Commit | Check | Result |
|---|---|---|---|
| `main`, `af105736` | | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/main-suite.log)) |
| fix only | `341a686e` | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/fix-commit-suite.log)) |
| fix and tests, `ce404c67` | `0452fee4` | `xvfb-run ./run-tests` | 406 passed ([log](logs/unit/tests-commit-suite.log)) |
| `main` plus the tests commit | | the two new tests | both fail ([log](logs/unit/main-plus-tests.log)) |
| fix and tests | `0452fee4` | `env TERM=dumb ./run-vim-tests` | pass ([log](logs/unit/vim.log)) |
| `main`, fix only, fix and tests | | `black -l80 --check`, `pylint qrexec` | 43 files unchanged, 10.00/10 on each ([main](logs/lint/main.log), [fix](logs/lint/fix-commit.log), [tests](logs/lint/tests-commit.log)) |

Reverting the fix from the final tree gives the same tree as `main` plus the tests commit. So the run above is also the third arm. The new tests fail without the fix, pass with it, and fail again with it reverted.

## Not covered

- A system running packages built from `main` (4.4). `main` is covered by the unit tests and lint above.
- Two systems connected over a network, with the `qubesair.SSHProxy` script. The commit first posted in the pull request was tested that way, and both commits give the relay the same string for every kind of target.
- Debian-based relay qubes, and a GuiVM other than dom0.

## Files

| Path | Content |
|---|---|
| `logs/unit/` | the test suite on `main` and on each commit, the new tests on `main`, the vim tests |
| `logs/lint/` | black and pylint on `main` and on each commit |
| `kit/` | the container definitions and the scripts that ran these checks |

The logs don't name the build host, and the working directories of the scripts are shortened.

Written with AI assistance: the commit split, the checks and this page are AI work, and none of it was checked by hand.

<!-- models: QubesOS/qubes-core-qrexec#263 -->
## Models used for each step of QubesOS/qubes-core-qrexec#263

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon (the redirect case: audit session 'Deep audit h02 qrexec policy engine' ses_dcd871c12ffepFeNnd5RNmPt1K, 1 Dec, per RESUBMIT-ATTRIB/attribution.json); the @default symptom was reported by a person, marmarek, in QubesOS/qubes-issues#10914 |
| verification | Claude Fable 5.2 (lanes ADV20-REMOTEVM and RESUBMIT-CODE-core-qrexec, live runs on bare-metal Qubes OS 4.3.2, 14 Dec); per-commit unit tests and lint of this split: Claude Opus 5.5 (lane RESUBMIT-V3-core-qrexec-2, 16 Dec) |
| code | Claude Fable 5.2 (lane RESUBMIT-CODE-core-qrexec, transcript /srv/lanes/RESUBMIT-CODE-core-qrexec/out.jsonl on aws2; tree ce404c67 reused unchanged); commit split and tests-commit message: Claude Opus 5.5 (lane RESUBMIT-V3-core-qrexec-2, /srv/lanes/RESUBMIT-V3-core-qrexec-2/out.jsonl) |
| review | Claude Opus 5.5: judge JQ-ADV20-REMOTEVM (14 Dec) and SEC-GROUNDS-20261214 (14 Dec), per RESUBMIT-ATTRIB, GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5: council RESUBMIT-CODE-core-qrexec-263 rounds 1-4 (14 Dec), round 4 shape ship on ce404c67, GPT 6.3 Astra: this lane's plan round 1 (blocking, answered) and shape round 2 (ship on ce404c67), GPT 6.3 Astra: prose cut and reader round 1 (clean) |
| text | Claude Fable 5.1 via prose_writer.py (WRITER-OUT model=claude-fable-5-1), cut by GPT 6.3 Astra; FACTS.md, the restored shown-fact sentence and the disclosure sentence by Claude Opus 5.5 (this lane); proof README by Claude Opus 5.5 |
| kind judgement | sec:mid, set on 14 Dec by the SEC-GROUNDS-20261214 judge (Claude Opus 5.5) with the four grounds; unchanged here |
<!-- /models: QubesOS/qubes-core-qrexec#263 -->
