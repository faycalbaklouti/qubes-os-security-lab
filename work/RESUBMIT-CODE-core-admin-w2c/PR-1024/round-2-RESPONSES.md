# Responses, round 2 (patch), QubesOS/qubes-core-admin#1024

Author: anthropic/claude-fable-5-2. Critics with a valid answer: openai/gpt-6.3-astra (G),
ai-gateway/gemini/gemini-4-neon (N), anthropic/claude-opus-5-5 (O). Six blocking points: the
check-then-wait gap of the queue guard (G1), a flaky test (G2, N1), an unbounded wait in a test
(G3), the missing run of the patched packages (O1), and the separate `tests:` commit (O2).

After the round: two commits on d6f47cb4 instead of three.
1. 267419dc `backup: close the target's stdin before waiting for it` (the reported hang, three
   tests, `Fixes QubesOS/qubes-issues#9739`).
2. 3a6fcb9e `backup: report write errors when the send queue is full` (the full-queue hang, one
   test).
Tree 427ffeba. `git diff --shortstat d6f47cb4`: PR head 201 insertions and 4 deletions, round-2
tree 79 and 6, now 86 and 5 (`qubes/backup.py` 5 and 3, tests 81 and 2). The 7 more insertions
than in round 2 are in the tests and answer G2, G3 and one of N's points: the stand-in target
reads its line first (the call now spans three lines), the cancel test runs inside one bounded
helper, and the mocked target has a name. `qubes/backup.py` lost one line.

## Blocking

G1. `if not send_task.done()` is a snapshot: when the source fails (or the user cancels) while the
queue is full, and the sender then fails before it takes another chunk, `put(QUEUE_ERROR)` still
waits. Outcome: out of scope, kept as its own tracker item (`PR-1024/TRACKER-NOTE.md`, item 1); the
guard stays. Reasons:
- It is on main today, with or without this PR, and the revision makes it no worse. The PR's
  current head covers it with `asyncio.wait` on a put task and the sender; that form leaves the put
  task pending when `backup_do()` is cancelled during the wait, and its tests rely on sleeps.
- It needs two failures in a row within the time of one chunk. It was not seen on the built
  package: the live runs (S1 to S3, K1 to K4, table under O1) end with the right error with the
  guard. G's reproduction is a unit harness with a producer that raises at the moment the queue is
  full. A new branch needs a failure reproduced on the built package (C3.8 b).
- What the guard fixes is the order that was seen live on the stock package (S3: the target runs out
  of space with chunks waiting). There the sender is always done before `backup_do()` reaches the
  `except` block, because `_cancel_on_error()` cancels the producer only after the sender ended.
- In the remaining order a cancel ends the wait, as on the stock package: in the stock S3 run SIGINT
  interrupted the same pending put and the target's error was reported.
- Maintainers' preference: the smallest change that fixes what was reproduced (repository guide,
  sections 5 and 8; https://github.com/QubesOS/qubes-core-admin/pull/999). N and O chose the guard
  for the same reason.
FACTS.md names this order as the one limitation, so the PR text doesn't claim it, and the tracker
note describes a form without a pending task (start the put as a task, await `send_task`, cancel
the put) for a later change if a maintainer asks for it.

G2, N1. `test_030_target_vm_error` could fail with `BrokenPipeError`: fixed in the test. The stand-in
target reads the directory line before it prints its error and exits:
`read -r dir; echo No space left >&2; exit 1`. 200 runs of the class in a row pass
(`logs/1024-final-arms.txt`).

G3. `started.wait()` in the cancel test had no limit: fixed in the test. The whole
`cancel_backup()` coroutine runs under `asyncio.wait_for(..., 10)`, and its `finally` cancels the
backup task, so neither a backup that never starts nor one that never ends can stall the suite.

O1. The patched packages had not been run: done. Qubes OS 4.3.2 lab, packages built from v4.3.53
plus the `qubes/backup.py` hunk of the first commit and of both commits (the installed file has the
sha256 of each build), 18:10 to 18:20 UTC, stock before and after:

| Scenario | stock 4.3.53 | first commit | both commits |
|---|---|---|---|
| S1 source error, backup to a qube | no result after 60 s | the source error after 8 s | after 7 s |
| S2 Ctrl-C during a backup to a qube | still running 30 s later | ends after 4 s | after 2 s |
| S3 target out of space, chunks waiting | still running 60 s after the target ended | the same | the target's error, no wait |
| K1 to K4 (target out of space with no chunk waiting, /dev/full in dom0, normal backup to a qube and to dom0 with verify) | pass | pass | pass |

So the first commit alone still hangs in S3 and the second ends it. Logs: `lablogs2/backup-*.log`.

O2, G4, N5. A `tests:` commit of its own without a maintainer asking: fixed, folded into the first
commit. Its body has one sentence for the test helper: "run_backup() in the tests now limits a
backup to 10 seconds, so a hang fails the test."

## Non-blocking

G5. Fixture, class docstring, subprocess helper and the timeout: kept. The target-error test stays:
it guards the behaviour of Marek's 5e6ba4ff that the first commit must keep.

G6, N4. "Limit each test backup to 10 seconds" claimed more than the change: fixed, the sentence
names `run_backup()`.

G7. The deletion, the source-error test and the cancel test: kept. The early-cancel problem on 4.3
stays outside (tracker note, item 2).

G8, N3, O4. "the service exits only on EOF" was absolute and repeated "service": fixed.
"backup_do() waits for the target's qubes.Backup service before closing its stdin. A healthy target
exits only on EOF."

G9, N2, O5. Body of the queue commit: rewritten in short sentences without "the put of": "A backup
hangs when writing it fails while the queue of chunks is full. For example, a slow target qube runs
out of space. send_task is done by then, so nothing makes room in the queue for QUEUE_ERROR. Skip
QUEUE_ERROR when send_task is done. backup_do() then reports the write error." The body says "when
send_task is done", which is what the guard checks (G1).

G10. `range(20)` depended on the queue size: fixed, `range(queue.maxsize + 2)`, with a comment that
says what the two extra chunks are for. Docstring: "A write error is reported even when the send
queue is full."

G11, N3, O8. Checker warnings, one sentence each. `prefix`: the history of `qubes/backup.py` uses
`backup:` (Marek's 5e6ba4ff, ec10371a and 8a04abe4). S3 on "is done" (twice, low): "done" is the
state of the task, asyncio's own word, not a passive. `Fixes QubesOS/qubes-issues#9739` is on the
first commit, the bare reference on the second.

N6. The queue test uses the local `/dev/full` path, not a target qube: kept. The guard doesn't
depend on the path and the local variant needs no timing; the target-qube path is covered by the
live S3 run. FACTS.md says so (also O10).

N7, O7. `style-check --kind shape` warns `old-tests` (2 lines removed from existing tests). The
sentence: the two lines are the class docstring, which now also covers a target qube, and the
unbounded `run_until_complete(self.backup.backup_do())` in `run_backup()`, replaced by the bounded
call so that a hang fails a test instead of stalling the CI job.

N8, O3. Comma splice in the code comment, and the unnamed mock: fixed. "vmproc_task is awaited in
the finally block, after closing the target's stdin: a healthy target exits only on EOF", and
`self.backup.target_vm.name = "target"`.

O6. One sentence about the tests after the squash: done, see O2.

O9. The order the guard leaves: see G1.

## Unit arms on the two commits (`logs/1024-final-arms.txt`)

- Base `backup.py` with the head's tests: `test_031`, `test_032` and `test_040` fail (10 s limit).
- First commit's `backup.py` with the head's tests: only `test_040` fails.
- First commit as committed: 14 passed. Head: 15 passed. 200 runs of the class in a row pass.
- Lint on the head: black 26.12.0 passes; pylint 4.2.0 exits 2 with five `import-error` lines for
  `sphinx` in `qubes/dochelpers.py`, on the base and on the branch; mypy 1.16.0, run without
  `--install-types --non-interactive` (no network in the container), reports no issues in 63 source
  files (`logs/ci2-new-1024.log`).
