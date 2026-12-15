# Decision: QubesOS/qubes-core-admin#1006, no revision now (the rewrite fails a live check)

Planned and written on 14 Dec 2026 by Claude Fable 5.2 as the code author under the rules adopted that day.
The decision below was taken on 15 Dec 2026 by Claude Opus 5.5, the lane's writer while Fable 5.2 access is
constrained, after the live checks of sessions 7 and 8.

## The PR

"qmemman: do not re-balance surplus on every meminfo update [perf:mid]", head 8b194aea, two commits:
`qubes/qmemman/systemstate.py` +162/-19, `qubes/tools/qmemmand.py` +60/-2, tests +996. It is open since 9 Dec
for QubesOS/qubes-issues#11121, which marmarek opened in September. GitHub reports it as conflicting with main
(`mergeable_state: dirty`; re-read on 15 Dec at 13:37 UTC, nothing new).

ben-grande reviewed it on 10 Dec at 18:46 UTC. He asked for two commits, one with tests of the behaviour before
the change and one with the change and its tests, for texts that are easier to read, and when
`has_unknown_domains()` is needed. We answered six minutes later and pushed the split. Nobody has written since,
so no answer is owed on the thread.

## Decision

Send nothing now. The PR stays as it is, no queue item is written, and the rewrite stays in this lane as a
record: branch `w2a-1006` (commits 1751c3fd and 5750492f on main a9419362, tree
18743312d30c6562438c5bf47d9beb432e4112a2; `git diff --shortstat` against the base 1218 insertions and 21
deletions on the PR head, 149 and 1 on the rewrite).

The reason: in a controlled live check the rewrite makes a qube that suddenly needs more memory than it has wait
longer for it. It swapped about twice as much as the signed package, and in one of four tries its allocating
process was killed. The plan lists "a qube that allocates memory at once still gets it" among the things that
must keep working (PLAN.md, verification item 2), so the rewrite can't go out, and patching it now would be a
new design that needs its own plan, council and live runs.

## Owner of the state (unchanged)

`SystemState.is_balance_req_significant()` decides whether `do_balance()` applies a computed request; its comment
says it exists "so that we do not trash with small adjustments". The rewrite added one condition there: a request
that only moves surplus memory waits until 5 seconds have passed since the last applied balance.

## What the live checks show

All runs on bare-metal Qubes OS 4.3.2 (KSM off), `qubes-core-dom0` 4.3.53 signed against 4.3.53 rebuilt with the
two commits (release tag `w2a1006bp2`), under the host lock, stock package restored after each session with
`rpm -V` as before.

Session 8 (15 Dec, 15:07 to 15:17 UTC, PR-1006/logs/controlled-session-8/): four qubes with 12000 MiB `maxmem`
each get their share of the spare memory; another qube's report triggers a balance; right after it, one qube
allocates 1500 MiB more than its current target at once. Arms in the order stock, rewrite, stock, rewrite, two
repetitions each.

| arm | target before | allocation | result | pages swapped out | first raise of its target |
|---|---|---|---|---|---|
| stock | 4465 MiB | 5965 MiB | 1.82 s | 137,746 | after 0.25 s, then 4 more raises to the maximum by 2.2 s |
| stock | 4387 MiB | 5887 MiB | 1.88 s | 124,572 | after 0.72 s, maximum by 2.1 s |
| rewrite | 4428 MiB | 5928 MiB | process killed | - | after 1.70 s, the only raise in 8 s |
| rewrite | 3313 MiB | 4810 MiB | 2.75 s | 348,380 | after 1.43 s, next one at 3.40 s |
| stock | 2435 MiB | 3935 MiB | 1.94 s | 89,763 | after 0.11 s, maximum by 3.5 s |
| stock | 3431 MiB | 4931 MiB | 2.15 s | 181,763 | after 0.44 s, maximum by 3.0 s |
| rewrite | 3678 MiB | 5178 MiB | 2.05 s | 241,794 | after 0.56 s, one more at 1.59 s |
| rewrite | 3495 MiB | 4995 MiB | 2.23 s | 240,483 | after 0.65 s, one more at 1.57 s |

"Process killed" is bash's report of a SIGKILL to the allocating process inside the qube; the qube's
out-of-memory killer is the likely sender, but the qube's kernel log was not kept. The target timelines come from
a XenStore recorder in dom0 (`rec-*.txt`).

The cause, read from those timelines and the code: while the growing qube still holds more than its preferred
memory (1.3 times what it uses), the requests that raise its target count as surplus moves, so the rewrite lets
one through and then waits up to 5 s. The signed package applies one on every report and gives the qube memory
ahead of its need. The existing exemption (a qube below its preferred memory) comes in only once the qube uses
more than 77% of its memory, which a fast allocation reaches before the other qubes have given memory back.

Session 7 (15 Dec, 14:37 to 14:42 UTC, PR-1006/logs/diag-session-7/) explains why sessions 2 and 5 disagreed:
when no balance had run since the qubes started, the allocating qube got its maximum at once with both packages
(1.11 s against 1.17 s), and the result of step R1 depended on how the spare memory was split when it started,
which those runs didn't control. Session 8 controls it.

What the rewrite was meant to show still holds: in session 2's window with three qubes changing their memory use,
`memory/target` writes fell from 1936 to 210 in 180 s and the CPU time of `xen-balloon` in an idle qube from
16.4 s to 4.9 s (PR-1006/logs/live-session-2/). So the trade-off is real, and the limit as written costs a qube
that needs memory quickly.

## Not tested

- The PR's own head (8b194aea) and the rebased version held as REBASE-1006-revision. Both postpone surplus-only
  balances with a timer, so they may delay a growing qube the same way; there is no 4.3 build of that design on
  the test host, and its second commit doesn't apply to release4.3. That item should stay held until the same
  check runs on the design that would be sent.
- A build of main: its qubesd doesn't run on the libvirt of Qubes OS 4.3.2 (NOTES.md, incident of 14 Dec).

## What a next attempt needs

A condition that keeps the limit for the swings of idle qubes and lets a qube whose use grows get memory at once,
tested with the replay of marmarek's log (PR-1006/logs/replay-11121.md) and with session 8's check, before a
plan round. One candidate, not written or tested: treat a request as more than a surplus move when a qube's
preferred memory is above half of its current target, so a qube that starts to use its memory is served before
it runs short. The doubling variant (branch `w2a-1006-double`, b4f41615) does not help here: in session 8's
case the targets grow by less than double per balance.

## Is it a security item

No. `perf:mid`, the issue's kind. The user stopped non-security submissions on 14 Dec; this item would have been
a revision of an open PR, prepared because the lane's task asks for it, and it doesn't go out.

## Council

Record: `/srv/lanes/council/RESUBMIT-w2a-PR1006/` on aws2, copy in `COUNCIL/RESUBMIT-w2a-PR1006/` on the lab host.

| round | kind | critics | result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (Claude Opus 5.5 returned nothing) | blocking, 15 points, answered; all chose option B |
| 2 | patch | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 9 points, answered (three fixed, two rejected) |

No further patch or shape round: the rewrite failed a live check before it, and nothing ships.

## Where the evidence is

- Session 8 (the controlled check): PR-1006/logs/controlled-session-8/ (session.txt, swaps.log, four arm logs,
  eight XenStore recordings, the qmemman journals); scripts tools/e2e-s6/diag2-1006.sh and session-8.sh on aws2.
- Session 7 (diagnostic): PR-1006/logs/diag-session-7/.
- Session 2 (the windows and steps R1 to R4 of the rewrite): PR-1006/logs/live-session-2/.
- Unit arms and mutations, CI's commands: PR-1006/logs/unit-arms-and-mutations.txt, PR-1006/logs/ci-commands.txt
  (1078 passed against 1072 on main, the same 50 container storage failures; black, pylint, mypy as main).
- The tracker note for whoever continues: TRACKER-NOTES.md, section 6.
