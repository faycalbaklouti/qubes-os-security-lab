# QubesOS/qubes-core-qrexec#259: qrexec-agent stops waking up every second when idle

With this pull request, an idle qrexec agent no longer wakes up every second. The main loop keeps its 1 s timeout only while an incomplete trigger request is waiting. SIGTERM is blocked outside `ppoll()` like SIGCHLD, and a pending SIGTERM ends the loop. The data handling process unblocks SIGTERM again. Two commits on `main` `af105736`:

1. `agent: do not wake up every second when idle`, the fix in the agent (tree `9cf99e1d`).
2. `tests: check qrexec-agent idle wakeups and SIGTERM handling`, three socket tests (tree `d1bfa463`).

Signing changes the commit hashes but not the trees, so the results below name trees.

## End-to-end result (16 December)

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1, dom0 packages unchanged (official `qubes-core-qrexec` 4.3.15-1.fc41). KSM is off on this machine. The change was applied to `v4.3.15` and built as qube RPMs, release `4.3.15-1.fc44.pr259`. Only a clone of `fedora-44-xfce` got them. The changed lines are the same as in the fix commit. On 4.3.15 only the context around `handle_new_process()` differs, because 4.3.15 lacks one of its parameters ([patch on 4.3.15](build/backport-4.3.15.patch)).

Three throwaway qubes took part. `qube-stock` ran the official agent 4.3.15-1.fc44, and `qube-change` ran the agent with the change. `qube-target` received the calls and ran the official agent. A detached sampler inside each qube read the context switches of the agent's main thread from `/proc` every 60 s, with no qrexec calls to the qubes during the windows.

| Measurement | `qube-stock`, official agent | `qube-change` |
|---|---|---|
| Idle, three 60 s windows | 60, 59, 60 | 0, 0, 0 |
| First 4 s with an incomplete trigger request waiting | 4 | 4 |
| The 60 s after the agent dropped that request | 60 | 0 |
| "Timed out waiting for trigger request" in the agent log | 1 | 1 |
| Idle after the official packages went back into the template of `qube-change`, three 60 s windows | | 60, 59, 60 |

The incomplete request was one byte, sent to the agent's trigger socket and held open. Both agents dropped it after 5 s.

## Must keep working

Each item ran in both `qube-stock` and `qube-change`, with the same result:

| Behaviour | Result in each of the two qubes |
|---|---|
| 200 allowed calls to `qube-target`, eight rounds of 25 alternating with the other qube, 30 s limit per call | 200 answered, none hung |
| A call that the policy denies | "Request refused", exit code 126 |
| 200 `qvm-run` calls, 100 as the default user and 100 as root | no failure (28.6 s and 29.2 s) |
| Signal masks during a root service call | data handling process: nothing blocked; its `logger`: SIGCHLD only (`0x10000`); SIGTERM (`0x4000`) blocked in neither |
| `systemctl restart qubes-qrexec-agent` three times (SIGTERM), then a call | 43 to 57 ms and 38 to 53 ms, the call answered |
| Shutdown time | 2.5 s and 2.6 s |

The full log is [run.log](logs/live/run.log). Five earlier attempts in it gave no numbers: two idle measurements, where the sampler didn't start, and three revert runs. The log shows each of them and marks the one that was stopped. The `EOF: command not found` lines come from a quoting mistake in the script, after each measurement had finished. A download error during setup didn't affect the run: the package lines right after it show which agent each qube ran. The script in [kit/](kit/) is its last version, with the fixes made after the failed attempts.

Earlier runs tested the commit first posted in the pull request, which computed the exact time to the next expiry. One ran on bare metal on 12 December ([record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f1115627b62fa18ecf73f0369c926c3fe6131d6c/proofs/QubesOS__qubes-core-qrexec__259/README.md)). In a nested lab, 2 of 400 allowed calls hung with either agent, all in the data vchan setup of dom0 ([record](https://github.com/faycalbaklouti/qubes-os-performance-review/blob/6b3d17ada400f3082ff1086589324228000488b3/impl/vm-idle/evidence/live-lab-qrexec-agent/README.md)). The 400 alternating calls above are the comparison for this revision.

## Checks of the two commits (16 December)

All checks ran in a Fedora 41 container with the CI's package list and `qubes-core-vchan-socket` at `e1da6dac`. Lint ran the way the shared `.lint` job runs it. Each log's first line names the tree it ran on.

| Tree | Check | Result |
|---|---|---|
| `main` | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/main-suite.log)) |
| fix only | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/fix-commit-suite.log)) |
| fix and tests | `xvfb-run ./run-tests` | 407 passed ([log](logs/unit/tests-commit-suite.log)) |
| fix and tests | `USE_ASAN=1 xvfb-run ./run-tests` | 407 passed ([log](logs/unit/tests-commit-asan.log)) |
| fix and tests | `env TERM=dumb ./run-vim-tests` | passed ([log](logs/unit/tests-commit-vim.log)) |
| `main` plus the tests commit | the three new tests | idle and busy-agent tests fail, data-process test passes ([log](logs/unit/main-plus-tests.log)) |
| the fix without the pending-SIGTERM check ([diff](kit/without-pending-check.diff)) | the three new tests | only the busy-agent test fails ([log](logs/unit/without-pending-check.log)) |
| the fix without the unblock in the data handling process ([diff](kit/without-unblock.diff)) | the three new tests | only the data-process test fails ([log](logs/unit/without-unblock.log)) |
| both commits | `black -l80 --check`, `pylint qrexec` | 43 files unchanged, 10.00/10 ([fix](logs/lint/fix-commit.log), [tests](logs/lint/tests-commit.log)) |

Reverting the fix from the final tree gives the same tree as `main` plus the tests commit, so that run is also the third arm.

## Not covered

- Debian and Arch templates. They build the same agent code.
- A system with packages built from `main` (4.4).
- Power draw. The measurement counts wakeups of the agent, not watts.

## Qube names in these files

The test machine is shared, so the throwaway qubes had a lane prefix there. The logs and scripts here use role names instead, such as `qube-stock` and `qube-change`. They don't name the build host, and the working directories of the scripts are shortened.

Written with AI assistance: AI models rewrote the patch, ran every test on this page and wrote it, and nothing was checked by hand.

<!-- models: QubesOS/qubes-core-qrexec#259 -->
## Models used for each step of QubesOS/qubes-core-qrexec#259

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: no lane or session record names the finder) |
| verification | Claude Opus 5.5 (lane L3-e2e-ipc, bare-metal run of 12 Dec, per RESUBMIT-ATTRIB); unit checks, arms, lint and the bare-metal run of 16 Dec: Claude Opus 5.5 (lane RESUBMIT-V3-core-qrexec-2, /srv/lanes/RESUBMIT-V3-core-qrexec-2/out.jsonl) |
| code | Claude Opus 5.5 (lane RESUBMIT-V3-core-qrexec-2: every changed line written again on 16 Dec, transcript /srv/lanes/RESUBMIT-V3-core-qrexec-2/out.jsonl); the posted commit 5bd47686 was also Claude Opus 5.5's (session 01a25998-f576-7f69-91f2-8cec161619e5, per RESUBMIT-ATTRIB) and is replaced; the 15 Dec rework of lanes4 is not reused |
| review | Claude Opus 5.5 before posting (CJ-PX1, per RESUBMIT-ATTRIB), GPT 6.3 Astra: this lane's plan round 1 and patch round 2 (blocking, answered), shape round 3 (ship on d1bfa463), GPT 6.3 Astra: prose cut and reader rounds 1 and 2 (clean) |
| text | Claude Opus 5.5 via prose_writer.py (WRITER-OUT model=claude-opus-5-5), cut by GPT 6.3 Astra in two rounds; FACTS.md, the verbatim trace fold, the restored SIGCHLD clause and the disclosure sentence by Claude Opus 5.5 (this lane); proof README by Claude Opus 5.5 |
| kind judgement | perf:mid as judged before posting (no record names the judge: unknown); kept by this lane (Claude Opus 5.5): a measured idle-wakeup change with no security claim |
<!-- /models: QubesOS/qubes-core-qrexec#259 -->
