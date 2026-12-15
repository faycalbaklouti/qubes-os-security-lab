# Plan: QubesOS/qubes-core-admin#1006 (revision of our open PR)

Base: main a9419362 (the plan round ran on 54618967; the branch was rebased when main moved, without conflict).
The PR head 8b194aea conflicts with main since ben-grande's 7b50ef36 and 4db39d6c. An earlier lane rebased it:
`qubes/qmemman/systemstate.py` +184/-19, `qubes/tools/qmemmand.py` +61/-2, tests +1047 (48 tests and a fake-Xen
harness). Last word from a maintainer: ben-grande, 2026-12-10T18:46Z.

## Problem

Idle qubes can spend 20-40% of a CPU in `xen-balloon` (marmarek, QubesOS/qubes-issues#11121). In his November log
qmemman applied 354 balances during 661 memory reports in 82 seconds. The hosts had memory to spare. qmemman gives
all spare memory to the qubes in proportion to their preferred memory, so one report from one qube changes the
share of every qube. The request then moves more than `MIN_TOTAL_MEMORY_TRANSFER`, passes
`is_balance_req_significant()`, and qmemman writes a new target for every qube. Users reported similar CPU use in
QubesOS/qubes-issues#9227; the cause there is not confirmed.

## What the maintainers said

- marmarek, https://github.com/QubesOS/qubes-issues/issues/9227: giving qubes the spare memory "is by design -
  qmemman assign as much memory as possible (up to maxmem)".
- ben-grande on this PR, https://github.com/QubesOS/qubes-core-admin/pull/1006: he had not checked the code, asked
  for one commit with tests of the behaviour before the change and one with the change and its tests, and for
  readable texts. He asked when `has_unknown_domains()` is needed. Neither maintainer proposed a design.
- ben-grande's own fix for paused qubes waits for the next balance and adds no timer
  (https://github.com/QubesOS/qubes-core-admin/commit/d9fb66705a6cf74e109f4aa51332d93e44761624).

## Owner of the state

`SystemState.is_balance_req_significant()` decides whether `do_balance()` applies a computed request. Its comment
says it exists "so that we do not trash with small adjustments". It returns True at once in two cases: Xen free
memory is more than 15 MiB below the reserve, or the request gives more than 15 MiB to a qube whose target is
below its preferred memory. `do_balance()` is its only caller.

## Options

A. Keep the rebased PR: postpone surplus-only balances to one per 5 s, run the postponed one from a
   `threading.Timer` in qmemmand, five exemptions, a changed significance formula, a cache for
   `qmemman-avail-mem`. 266 changed non-test lines.

B. A limit in the owner, no timer. `is_balance_req_significant()` returns False when the request only moves
   surplus memory and the last applied balance is less than `SURPLUS_BALANCE_INTERVAL_S` (5) seconds old.
   - "Only moves surplus" is read from the request list in the loop that already computes each qube's preferred
     memory, with no extra pass: no request gives memory to a qube below its preferred memory, and none takes a
     qube down to its preferred memory. Every other request falls through to the existing test, as on main.
     That keeps the low-memory path (`balance_when_low_on_mem()` cuts donors to their preferred memory), a qube
     below its preferred memory (also by less than 15 MiB, also with an unknown target of 0), and a raised
     `maxmem` on a qube that needs it.
   - `do_balance()` records `time.monotonic()` right after the test passes, before the loop that sets targets, so
     a balance that stops early on a slow donor also counts and is not retried on the next report.
   - The time starts at `0.0`, which is longer ago than the interval on a running host (the monotonic clock
     counts from boot). `del_domain()` sets it back to `0.0` when it removes a domain, so the memory of a qube
     that shut down is handed out at once, as today.
   - A request that more than doubles a domain's target is not "surplus only" either (added after the first
     live run, see "What the live run changed"). The first share of a qube that just started is such a request.
   - `do_balance()` writes `qmemman-avail-mem` also when it applies no balance. Without that, a skipped balance
     would leave the file stale until the next applied one, and the preload code of disposables and the
     `memory_available` statistic read it.
   31 added non-test lines and 1 deleted in the final tree, all in `systemstate.py`; `qmemmand.py` is untouched.

C. Only correct the significance formula (do not count Xen free memory that no qube can take). Removes balances
   that change no target; not the ones in #11121, where targets change.

D. Withdraw the PR and leave the analysis on #11121.

## Trade-offs

- A replays a postponed balance within 5 s without waiting for another report. It pays with a timer thread, state
  in two modules and 48 tests.
- B has no timer. A skipped balance is not replayed: surplus is redistributed by the first report or domain
  change that comes after the interval, with the state of that moment. On a host where no report follows, the
  qubes keep the shares of the last applied balance for as long as that lasts. Nothing is short meanwhile in the
  sense of the two rules above; a qube that falls to its preferred memory is served at once. B states this limit
  in the description.
- B keeps `abs(xenfree - XEN_FREE_MEM_LEFT)` in the test. When every qube is at its `maxmem` and more than
  200 MiB stay free, qmemman still rewrites unchanged targets, now once per interval instead of on every report.
  Fixing the formula is C's subject and stays out to keep the PR to one problem.
- Model replay of the 82 s of reports in marmarek's log through qmemman's own code (a model, not a live test),
  with the final code and intervals of 1, 2, 3, 5 and 10 s: logs/replay-11121.md. Stock applies 337 balances, the
  final code 15 at 5 s. No number from the 10 Dec bare-metal run is used for B: that run tested A.
- D gives up a fix for a problem the lead maintainer reported.

## What the live run changed

The first live run of B (14 Dec, 21:05 UTC, bare-metal Qubes OS 4.3.2, 4.3.53 package with the two commits)
showed the reduction it was meant to show: in a 180 s window with three qubes changing their memory use,
`memory/target` writes fell from 1936 to 210 and the CPU time of `xen-balloon` in an idle qube from 16.4 s to
4.9 s.

It also showed a regression. Four qubes were started one after the other, and 15 s later the last one allocated
3000 MiB at once. With the signed package that took 0.60 s and nothing was swapped. With B it took 2.63 s and
the qube swapped out 1.3 GiB. qmemman's log of that moment says that two of the qubes started before it still
held about 11200 and 5900 MiB, more than their new targets: the spare memory had gone to them, and the last
qube had not received a share. Its first share is a request that only moves surplus, it fell inside the
interval, and B skipped it. When the qube then needed memory, the others had to give it back first.

The unit tests did not show this, because no test started from a target that small compared with the share.

The fix stays in the owner and adds one term to the condition that already exists: a request that more than
doubles a domain's target is not limited. In the replay of marmarek's log the largest change of a target in one
balance is 21% of the old target (median 8%), so the term never fires on the thrashing that the limit is for.
A burst test with the signed package, B and this variant in one session decides whether it stays
(logs/live-session-4/).

## Which option the maintainers would prefer

B. The change sits in the function whose stated job is to stop thrashing and adds no pass over the qubes
(marmarek on https://github.com/QubesOS/qubes-core-admin/pull/999 asked for one function instead of extra passes).
It leaves the distribution policy alone, which marmarek called by design. It waits for the next event instead of
adding a timer, as ben-grande's d9fb6670 does. The median commit here changes 5 non-test lines (repository guide,
section 5).

## Commits

Two commits on main a9419362, replacing the PR's two (force-push; the PR conflicts and ben-grande asked for this
split). Author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned in the lane; the judge
signs the same trees. No `Co-authored-by` trailer.

1. `tests:` commit, passes on main: a `SystemState` test class in `qubes/tests/qmemman.py` with mocked `xc`/`xs`
   and the existing `construct_dominfo()`; tests that spare memory is handed out, that a qube below its preferred
   memory is served at once (also 10 MiB below it and with an unknown target), that donors are cut when memory is
   short, and that a removed domain's memory is handed out. On main these pass because nothing limits a balance;
   on commit 2 they hold the exemptions.
2. The change, with one test that fails without it: a second surplus-only balance inside the interval sets no
   target and still writes `qmemman-avail-mem`; after the interval it is applied. Body of 3-6 lines, last line `QubesOS/qubes-issues#11121` (related, not `Fixes`: why the idle qubes
   report swings is not known).

Naming follows `.pylintrc` (`TC_NN_Name`, `test_NNN_description`); the clock is a mock, no test sleeps.

## Verification of the B tree

1. Unit, three arms: commit 1's tests pass on main; commit 2's tests fail on commit 1 and pass on commit 2; they
   fail again with `systemstate.py` reverted. Full `./run-tests`, `black -l80 --check`, pylint and mypy as CI runs
   them, on main and on the branch.
2. Live: on bare-metal Qubes OS 4.3.2, KSM off, under the host lock, with the installed `qubes-core-dom0`
   4.3.53 and a package built from v4.3.53 plus the two commits (they cherry-pick onto v4.3.53 and release4.3
   without conflict). A build of main is not used on that host: main's qubesd needs a newer libvirt than Qubes OS
   4.3.2 has, and it doesn't start there (lane notes, incident of 14 Dec). So main is covered by the unit tests
   and CI's commands, and the installed-package run is on the 4.3 backport. Count balances and `memory/target`
   writes per window with qubes changing their memory use (stock, patched, stock again). Must keep working, each
   against stock: a qube that allocates memory at once still gets it; a start near the memory limit works;
   `qmemman-avail-mem` follows a shutdown; a raised `maxmem`. Stock package restored, `rpm -V` as before.
3. `git rev-parse HEAD^{tree}` of the tested head recorded for the shape round and the judge. Cherry-pick onto
   release4.3 checked and stated.

## For the prose step (not written by this lane)

Description and reply are written from FACTS.md after the shape round. The reply to ben-grande says in two
sentences that the timer and `has_unknown_domains()` are gone and what replaced them.

## Decision

B, chosen by the three valid critics of round 1 (GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; the Opus 5.5
critic returned no review). Their findings changed B: the limit now applies only to requests that move surplus,
domain removal clears it, and `qmemman-avail-mem` is written on skipped balances. Answers:
/srv/lanes/council/RESUBMIT-w2a-PR1006/round-1/RESPONSES.md.

Round 2 (patch; GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) kept B and raised five findings on its first
form. Three are fixed: an increase for a qube below its preferred memory counted as surplus (fixed in the
owner), the test module replaced the Xen bindings where they exist, and the commit messages claimed more than
the code does. Two are rejected, after a first fix that I took out again under qubes-code-quality C3.8: a check
of the unset time (it needs a monotonic clock below 5 s) and a guard for an empty request list (it happens right
after qmemman starts and only delays the first surplus balance by up to 5 s). Answers:
/srv/lanes/council/RESUBMIT-w2a-PR1006/round-2/RESPONSES.md.
