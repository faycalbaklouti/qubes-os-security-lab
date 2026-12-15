# Context for council RCW2B-1016 round 7 (patch), QubesOS/qubes-core-admin#1016

Written by Claude Opus 5.5 in a writer-gate session on 15 Dec 2026 (the gate chose Opus 5.5 because Claude
Fable 5.2 and 5.1 were not answering).

## What is judged

Commit 5eac9264 on `main` 54618967, tree a77cfdf7 (5 files, +111 -1, 22 changed non-test lines). The code is
Claude Fable 5.2's (commit e92e5710 of 14 Dec, judged in rounds 4 and 5) and has not changed since. This round
judges the commit message, which I wrote again in this session, together with the unchanged diff.

## Why this round runs

Rounds 4 and 5 judged e92e5710 and then cf25512c. The message of cf25512c had two sentences reworded in an
availability-fallback turn (Claude Opus 5.5, 15 Dec 03:09-04:04 UTC), which also wrote the answers to rounds 4
and 5. The lane's orchestrator asked for everything from that span to be redone, and for council rounds whose
artifacts changed in it to run again. Round 6 (shape) ended incomplete when the lane stopped (two answers, no
summary). So this round is a patch round on the message as it now stands, and a shape round on the same tree
follows.

## The message against the two earlier versions

Paragraph 1 is Fable's, with one change: "accepts the call and never answers, each request keeps" is now
"accepts calls and never answers them, each call keeps" (round 5, Claude Opus 5.5: one term per referent).

Paragraph 2:

- e92e5710 (round 4): "Give up after 20 seconds. qrexec-client already allows 10 seconds to connect, and the
  clockvm gets 10 more to answer. qvm-sync-clock now waits before it reads, because the read has no time
  limit. The date of a call that times out is discarded."
- cf25512c (round 5): "Give up after 20 seconds, which leaves room for the 10-second connection timeout of
  qrexec-client. qvm-sync-clock now waits before it reads, because the read has no time limit. So it doesn't
  use the date of a call that times out."
- now: "Give up after 20 seconds, which leaves room for the 10-second connection timeout of qrexec-client.
  qvm-sync-clock now waits before it reads, because the read has no time limit. On a timeout it exits without
  setting the clock."

Round 4's blocking point (all three critics): the last sentence claimed more than the runs show. `qubes.GetDate`
still passes a date it got before the limit on to the calling qube (case 7a), so only `qvm-sync-clock` leaves
the date unused. Round 4 also asked (GPT 6.3 Astra) for one limit instead of two successive ones. Round 5
(Claude Opus 5.5, non-blocking): "So" read as if it followed from the read having no time limit. The new last
sentence names what `qvm-sync-clock` does on a timeout.

## What the code does on a timeout

- `qubes.GetDate`: `p.wait(timeout=CLOCKVM_TIMEOUT)` (20 s); on `TimeoutExpired` it kills `qrexec-client`,
  reaps it, prints "clockvm timed out" to stderr and exits 1. Output the client wrote before that already went
  to the caller (`stdout=None`).
- `qvm-sync-clock`: `p.wait(timeout=CLOCKVM_TIMEOUT)` before `p.stdout.read(36)`; on `TimeoutExpired` it kills
  the client, writes "ClockVM <name> timed out, aborting!" and exits 1 before any code that sets the clock. The
  `with` block reaps the client.

## Evidence (attached)

- Unit tests in three arms and two mutations: `unit-arms.txt`. CI's commands (black, pylint, mypy, the full
  suite) on this tree: `ci.txt` (the same failures as `main` in the container; the two new tests pass).
- Nested Qubes OS 4.3.2, qubes-core-dom0 4.3.53 built with and without the commit, three arms each:
  `live-01` to `live-03` (cases 1 to 10), `live-21` to `live-23` (cases 7, 7a and 7b away from the hourly
  cron), `live-31` to `live-33` (case 11: 36 calls while the clock qube is silent for 30 s, then 24 more 55 s
  after the first). Burst probes: `live-14`, `live-15`.
- Bare-metal Qubes OS 4.3.2 with KSM off: `bm-01-bursts.log` (three bursts of 24 per arm), `bm-05-journal.log`
  (policy lines).
- Results that the message relies on:
  - Case 7, with the commit: `qvm-sync-clock` exits 1 after 20.1 s, the clock is unchanged and no client is
    left (stock: still running after 45 s).
  - Case 7a, with the commit: the qube gets the date and exit 1 after 20.2 s (stock: the caller's 90 s limit,
    one client left in dom0).
  - Case 7b: stock sets dom0's clock 119 to 120 s ahead from a date followed by 200000 bytes; with the commit
    `qvm-sync-clock` times out after 20.1 s and the clock is unchanged.
  - Case 10: a clock qube whose agent doesn't connect ends at about 10.1 s with exit 0 on both packages, so
    the connection timeout of `qrexec-client` still comes first.
  - Case 11: on stock 29 clients stay in dom0 at 10, 28 and 54 s, and none of the 24 later calls gets a date;
    with the commit 29 at 10 s, 0 at 28 and 54 s, and 20 of 24 later calls get a date.
  - Bursts of 24 with a clock qube that answers: as many calls are served with the commit as on stock (bare
    metal 20, 24, 24 with the commit; 20, 24, 24 and 22, 22, 18 on stock; every failure ends within 0.4 s).

## Question

Is every sentence of the commit message true for this code and these runs, and is anything in the patch
blocking? No code change is planned in this round.
