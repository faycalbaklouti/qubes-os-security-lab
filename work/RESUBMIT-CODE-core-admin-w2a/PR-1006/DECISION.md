# Decision: QubesOS/qubes-core-admin#1006, rewrite (1218 added lines become 149)

Decided on 14 Dec 2026 by Claude Fable 5.2, as the code author under the rules adopted that day.

## The PR

"qmemman: do not re-balance surplus on every meminfo update [perf:mid]", head 8b194aea, two commits:
`qubes/qmemman/systemstate.py` +162/-19, `qubes/tools/qmemmand.py` +60/-2, tests +996. It is open since 9 Dec
for QubesOS/qubes-issues#11121, which marmarek opened in September. GitHub reports it as conflicting with main
(`mergeable_state: dirty`, read on 14 Dec at 19:46 UTC, PR-1006/gh-recheck-1945/).

ben-grande reviewed it on 10 Dec at 18:46 UTC. He had not checked the code. He asked for two commits, one with
tests of the behaviour before the change and one with the change and its tests, and for texts that are easier
to read. He asked one question on the code, at `has_unknown_domains()`: "When does this happen?" We answered
six minutes later and pushed the split. Nobody has written since.

## Decision

Rewrite, much smaller. Two commits replace the PR's two, on main a9419362:

| | commit | what |
|---|---|---|
| 1 | 1751c3fdea42503bea36e8e6c057dc66d7c7e96b | `tests: cover SystemState.do_balance()`, 108 added test lines, passes on main |
| 2 | 5750492f1e874cb788c2779a4326dcddd169ebd9 | `Limit how often qmemman moves surplus memory`, 28 added and 1 deleted line in `systemstate.py`, 13 test lines |

Tree 18743312d30c6562438c5bf47d9beb432e4112a2. `git diff --shortstat` against the base: before
`3 files changed, 1218 insertions(+), 21 deletions(-)`, after `2 files changed, 149 insertions(+), 1 deletion(-)`.
The non-test part went from 222 added and 21 deleted lines in two files to 28 added and 1 deleted in one.

The split into two commits stays because ben-grande asked for it on this PR.

## Owner of the state

`SystemState.is_balance_req_significant()` decides whether `do_balance()` applies a computed request. Its
comment says it exists "so that we do not trash with small adjustments", and `do_balance()` is its only caller.
The limit is one more condition in that function. The time of the last applied balance is one attribute of
`SystemState`, written in `do_balance()` and cleared in `del_domain()`.

## Why the code on the PR head does not stay

- It postpones a balance and replays it from a `threading.Timer` in qmemmand. That puts state in two modules
  and adds a thread that has to agree with the main loop about what is pending. ben-grande's own fix for paused
  qubes in the same code waits for the next balance and adds no timer (d9fb6670).
- It needs `has_unknown_domains()` to keep the timer from handing out memory that a starting qube is about to
  take. That is the function ben-grande asked about. Without a timer there is nothing to guard.
- It changes the significance formula and remembers the last value written to `qmemman-avail-mem`. Both are
  separate ideas.
- It adds 39 tests in 7 new test classes, 996 lines.
- It conflicts with main since ben-grande's 7b50ef36 and 4db39d6c.

## What the rewrite does

When a request only moves surplus memory and the last applied balance is less than 5 seconds old,
`is_balance_req_significant()` returns False. A request is not "surplus only" when it gives memory to a domain
below its preferred memory or takes all the surplus of a domain. Those are decided as on main. Removing a
domain clears the time, so its memory is handed out at once. `qmemman-avail-mem` is written also when a balance
is skipped, because the preload code of disposables and qubesd's host statistics read it.

## What the rewrite gives up

A skipped balance is not replayed. Surplus is redistributed by the first report or domain change that comes
after the interval. On a host where no report follows, the qubes keep the shares of the last applied balance
until one does. No domain is below its preferred memory in that time.

The significance formula still counts Xen free memory that no domain can take. When every domain is at its
`maxmem` and more than 200 MiB stay free, qmemman rewrites unchanged targets once per interval instead of on
every report. That formula is its own subject (TRACKER-NOTES.md).

The cause of the reports themselves is not known: why idle qubes on marmarek's host report a changed memory use
several times a second. The commit refers to the issue with a bare line, not with `Fixes`.

## Why not withdraw

The lead maintainer reported the problem, with a log, and it is user-visible: idle qubes spend CPU time in
`xen-balloon`. Users reported similar CPU use in QubesOS/qubes-issues#9227. A maintainer has reviewed the PR and
asked for changes, and the PR can't be merged as it is. Answering a review on an open PR comes before
everything else (ben-grande on qubes-devel: "prefer PRs that were already submitted").

## Is it a security item

No. The tag stays `perf:mid`. This matters for the stop on non-security submissions (user, 14 Dec): the item is
the answer to a maintainer's review of an open PR, which the stop exempts. The queue item says so.

## What it was tested with

LIVE-RESULTS-PENDING

## Council

Record: `/srv/lanes/council/RESUBMIT-w2a-PR1006/` on aws2, copy in `COUNCIL/RESUBMIT-w2a-PR1006/` on the lab
host. Author: Claude Fable 5.2.

COUNCIL-TABLE-PENDING

## Mechanical checks

MECHANICAL-PENDING
