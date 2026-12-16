# QubesOS/qubes-core-qrexec#261: long qrexec requests, why the pull request was withdrawn

QubesOS/qubes-core-qrexec#261 was closed without merging because of the run below. A reworked version of its change makes the dom0 daemon and the qube agent move long control messages in parts, with the existing helpers `read_vchan_all()` and `write_vchan_all()`. But while a qube still has the official agent, a dom0 daemon with the change lets a long call make that qube lose qrexec. Before, the qube that made the call lost it. The posted branch (head `2e2737bf`) wasn't run here. It probably behaves the same, because it also sends the command line in parts. The reworked version was never sent. It has two commits on `main` `af105736`:

1. `Read and write long qrexec requests in parts`, the fix (tree `551b0ef9`).
2. `tests: cover control messages larger than the vchan ring`, five socket tests (tree `e1083e86`).

## End-to-end result (16 December)

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1, official dom0 packages `qubes-core-qrexec` 4.3.15-1.fc41. The change was applied to `v4.3.15` ([patch on 4.3.15](build/backport-4.3.15.patch), the same changed lines as the fix commit) and built as dom0 and qube packages. A qube's agent comes from its template. Its dom0 daemon is the binary installed when the qube starts, so the dom0 package with the change was installed only while three of the qubes started. The log records the binary each daemon ran.

| Qube | Agent | Its dom0 daemon |
|---|---|---|
| `qube-official-a`, `qube-official-b` | official | official |
| `qube-change-a`, `qube-change-b` | with the change | with the change |
| `qube-old-agent` | official | with the change |
| `qube-old-daemon` | with the change | official |

Before the long calls, every short call between the six qubes reached its service, and every dom0 call worked. The full log is [run.log](logs/live/run.log), and the script is [kit/e2e-261.sh](kit/e2e-261.sh).

| Long message | Official packages | With the change | New daemon, official agent in the target |
|---|---|---|---|
| A qube calls another with a 4,500-byte argument | "Request refused"; the caller's daemon exits: "Error while vchan recv params4(service_name), exiting" | delivered (`arglen=4500`), both daemons keep running | the caller times out after 60 s; the target's daemon exits: "Error while vchan send buf, exiting" |
| dom0 sends a 5013-byte command line with `qrexec-client -d` | the target's daemon exits: "Error while vchan send buf, exiting" | `wc -c` prints 5001, for an explicit user and for `DEFAULT` | not run |

With `qube-old-daemon` as the caller, the long call failed the same way as with the official packages, because that qube's daemon is the official one.

After the long calls, only `qube-change-a` and `qube-change-b` still had qrexec. For the four other qubes, the daemon's socket was gone (`connect /var/run/qubes/qrexec.<qube>: No such file or directory`) until they restarted. That includes `qube-old-agent`, whose only long message was the call made to it.

So with the change, a long call no longer costs the caller its qrexec. But when dom0 has the change and the target still has the official agent, the target loses qrexec instead. That happens during an update, and in qubes whose templates update later. With the official packages, the caller's own daemon exits before anything is forwarded. A request short enough to pass it gives a command line that is shorter still. The command line carries the source name, at most 31 characters, where the request carries a 64-character target field. So one qube can't make another lose qrexec this way. That is read from the message layouts, not tested.

Two things in the log need care. The "daemon up (pid N)" lines come from a check that finds the oldest process with the daemon's command line, and after a daemon exits that can be a leftover child. The daemon log lines ("exiting") and the later failed calls show which daemons were gone. In the lists of short calls, the printed `exit=` is the status of a `tr` in the pipeline. So the output shows the result there: `arglen=5 … 3` means the service ran, while "Request refused" or a socket error means it didn't.

The 12 December run of the first version of this pull request reported that long dom0 command lines already worked with the official packages ([record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/README.md)). That run used `qvm-run`, which passes the command to `qubes.VMShell` on standard input, so its command line stayed short. The `qrexec-client -d` run above sends the long command line itself.

## Checks of the two commits (16 December)

All checks ran in a Fedora 41 container with the CI's package list and `qubes-core-vchan-socket` at `e1da6dac`. Lint ran the way the shared `.lint` job runs it. Each log's first line names the tree it ran on.

| Tree | Check | Result |
|---|---|---|
| `main` | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/main-suite.log)) |
| fix only | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/fix-commit-suite.log)) |
| fix and tests | `xvfb-run ./run-tests` | 409 passed ([log](logs/unit/tests-commit-suite.log)) |
| fix and tests | `USE_ASAN=1 xvfb-run ./run-tests` | 409 passed ([log](logs/unit/tests-commit-asan.log)) |
| fix and tests | `make -C fuzz test` | passed ([log](logs/unit/tests-commit-fuzz.log)) |
| fix and tests | `env TERM=dumb ./run-vim-tests` | passed ([log](logs/unit/tests-commit-vim.log)) |
| `main` plus the tests commit | each of the five new tests alone | each blocks and was stopped after 60 s ([logs](logs/unit/)) |
| fix and tests | each of the five new tests alone | each passes in about 0.3 s ([logs](logs/unit/)) |
| both commits | `black -l80 --check`, `pylint qrexec` | 43 files unchanged, 10.00/10 ([fix](logs/lint/fix-commit.log), [tests](logs/lint/tests-commit.log)) |

Reverting the fix from the final tree gives the same tree as `main` plus the tests commit, so those runs are also the third arm. On unfixed code the tests block instead of failing, because the stuck daemon or agent waits inside the vchan library, which retries its wait after the test's SIGTERM.

## Not covered

- Two long messages crossing in both directions at the same moment. Both sides would then wait for each other to read.
- A Debian or Arch template, and packages built from `main` (4.4).

## Qube names in these files

The test machine is shared, so the throwaway qubes had a lane prefix there. The logs and scripts here use the role names of the first table instead. They don't name the build host, and the working directories of the scripts are shortened.

Written with AI assistance: AI models rewrote the patch, ran every test on this page and wrote it, and nothing was checked by hand.

<!-- models: QubesOS/qubes-core-qrexec#261 -->
## Models used for each step of QubesOS/qubes-core-qrexec#261

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution record) |
| verification | Claude Opus 5.5 (12 Dec, lane L3-e2e-ipc; attribution record); Claude Fable 5.2 and Gemini 4 Carbon named as reviewers in the tracker advisory (attribution record), Claude Opus 5.5 (this lane, 16 Dec: live run on a bare-metal Qubes OS 4.3.2 machine with KSM off, unit, ASan, fuzz and lint runs; transcripts out.jsonl and attempt-1/out.jsonl on aws2 show only Claude Opus 5.5) |
| code | Gemini 4 Carbon wrote 35 of the 50 distinct added lines of 2e2737bf (attribution record); the 16 Dec revision written by Claude Opus 5.5 in this lane is not shipped; nothing is pushed |
| review | unknown before posting (attribution record), Gemini 4 Neon (this lane, plan round 1), GPT 6.3 Astra (patch round 2; shape round 3: shrink), council RESUBMIT-V3-core-qrexec-2-PR-261, GPT 6.3 Astra (reply round 1: cut and reader test, clean; council RESUBMIT-V3-core-qrexec-2-PR-261-close) |
| text | closing comment by Claude Opus 5.5 (prose_writer.py --kind reply in a clean context; /srv/prose-writer/RESUBMIT-V3-core-qrexec-2-PR-261-close/MODEL.txt; Fable unavailable at the writer gate), cuts by GPT 6.3 Astra, sentence splits and disclosure by Claude Opus 5.5 (this lane); proof README lead edited by Claude Opus 5.5 (this lane) |
| kind judgement | [bug:low] stays on the title; denial of service only (loss of qrexec for a qube), no security claim (Claude Opus 5.5, this lane) |
| decision | withdrawal decided by the orchestrator on 16 Dec (ORCHESTRATOR-DECISIONS.md), from this lane's live run (Claude Opus 5.5) |
<!-- /models: QubesOS/qubes-core-qrexec#261 -->
