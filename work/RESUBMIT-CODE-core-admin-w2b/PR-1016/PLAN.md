# Plan: revision of QubesOS/qubes-core-admin#1016

Author: Claude Fable 5.2. Base: `main` 54618967. Current PR: head d70e16bf, two commits, +184 -5 (see
`pr-1016-current.patch`). Revised on 2026-12-14 after council round 1; the decision is at the end.

## Problem

If the clockvm accepts a time request and never answers, dom0 waits for it forever. `qubes.GetDate` in dom0
passes each request on to the clockvm and waits without a time limit. `qvm-sync-clock` reads at most 36 bytes
of the answer, also without a time limit. Each such request keeps a `qrexec-client` (and its vchan) in dom0,
and a `qvm-sync-clock` run never ends. Any qube may call `qubes.GetDate` (`90-default.policy`).

## Options

A. A time limit on the wait, nothing else. Both scripts wait for `qrexec-client` with
   `p.wait(timeout=CLOCKVM_TIMEOUT)` (20 s since round 2, 10 s before). On `TimeoutExpired` they kill it, print one line to stderr and
   exit 1. `qvm-sync-clock` waits before it reads, so the read of 36 bytes can't block and a clockvm that sends
   a date and then stalls doesn't get its date accepted. One commit, 21 changed lines outside tests. Test: a
   small `qubes/tests/rpc_getdate.py` (named like `rpc_import.py`), one test per script; the clockvm's answer
   is a real process.

B. A plus a lock so that requests reach the clockvm one at a time (the current PR): a lock file in `/run/qubes`,
   a polling loop, a second 60 s limit, and the tests for them.

C. Put the limit below the scripts: a data timeout in `qrexec-client`, or qubesadmin's
   `run_service_for_stdio(timeout=)`. The first is another repository and a new option that both scripts still
   have to pass. The second calls `communicate()`, which reads the untrusted answer without a size limit, and it
   raises `TimeoutExpired` without killing `qrexec-client`.

## Trade-offs

- A ends every waiting client after the limit. It doesn't change how many can wait at the same moment. `main`
  serves about 31 simultaneous calls to the clockvm (33 grant pages each against dom0's limit of 1024, as
  #11373 says), and so does A. Only QubesOS/qubes-core-admin-linux#253 raises that limit. In our run of 12 Dec,
  60 callers with a clockvm that took 0.6 s got 31 answers on `main`.
- B serves them one after the other: 60 of 60 in that run, the last after 41 s. It also keeps the handlers of
  all waiting requests in dom0 for up to 60 s, and one stalled request delays every other by 10 s.
- The limit: `qrexec-client` itself gives up after 10 s if the clockvm's agent doesn't connect
  (`connection_timeout = 10`, qubes-core-qrexec `daemon/qrexec-client.c`) and then closes its vchan and
  exits. A limit of 10 s in the scripts would kill it just before that. So the limit is 20 s: 10 s for the
  connection and as much again for the answer, which is one `date` call.
- `qvm-sync-clock` keeps its `read(36)`, which bounds what an untrusted clockvm can send. Waiting first changes
  one case: a clockvm that sends more than a pipe buffer after its date now runs into the time limit instead of
  having the first 36 bytes accepted.
- The first commit of the current PR (dom0 as clockvm detected by name) is dropped. Its cause is qubesadmin's
  `klass` on a qube object fetched without listing, so the fix belongs there. Tracker note; clockvm = dom0
  stays broken as on `main`.
- A no longer does what our own issue #11373 asks for in its Expected section (a lock). The issue text has to
  change with the PR.

## What the maintainers would prefer, with evidence

A. Marek's c421dc2a (2015, "Prevent concurrent qvm-sync-clock calls") names this very hang, runs that "can
take a long time" and end up "blocking vchan resources". Its lock aborted a second run instead of queueing it,
and the 2017 rewrite 6da06d42 dropped it. A time limit does that job without keeping state. Unrelated changes
go into their own commit: "unrelated change, if valid, should be a separate commit" (ben-grande,
https://github.com/QubesOS/qubes-core-admin/pull/905). No maintainer has commented on #1016 or #11373.

Why the PR stays open although the finding is ours and the effect is denial of service only: it is already in
the maintainers' queue, the rewrite cuts it to 21 lines outside tests, and c421dc2a shows the maintainer fixed
this hang once before. Closing it instead is the judge's and the maintainers' call.

## Commit

One commit on current `main`, replacing both commits of the PR. Subject "Stop waiting for a clockvm that never
answers" (45 characters, no prefix). Body in commit-msg.txt: what waits without a limit and what that keeps in
dom0, then the limit and where its value comes from. Last line a bare `QubesOS/qubes-issues#11373`, because the
issue also asks for the grant-page limit.

## Verification

- Unit: both tests in three arms (commit, the two scripts from `main`, commit again) and two mutations.
- CI's commands on `main` and on the commit: `./run-tests`, black, pylint, mypy; pylint on the two scripts,
  which CI doesn't lint, compared with `main`.
- The commit cherry-picked onto `release4.3` (both scripts are identical there).
- Live: `qubes-core-dom0` built from the repository's spec for v4.3.53 plus the commit, on a Qubes OS 4.3.2
  dom0 in three arms (stock, patched, stock again). A clockvm that answers, one that never answers and one that
  sends a date and then stalls; `qubes.GetDate` from a qube and `qvm-sync-clock` in dom0; 24 callers at once;
  clockvm unset and clockvm halted.
- Not run: a real suspend and resume, after which every qube asks at once.

## Not in this revision

The lock, the grant-page limit, the clockvm = dom0 crash, the exit code of `qrexec-client`, any change to
qrexec or qubesadmin.

## Decision (after round 1)

Option A, one commit, +112 -1 (21 changed lines outside tests): 729f95fe, tree d985c600. The three critics
who answered chose A. Every point is answered in `/srv/lanes/council/RCW2B-1016/round-1/RESPONSES.md`. Changed
from the first plan: no timer thread in `qvm-sync-clock` (it waits with a limit before it reads, so no partial
answer is accepted), a message that names the timeout, and the test module's registration and package entry.

## Decision (after round 2)

Round 2 judged 729f95fe and blocked on three things, all fixed in commit cec8ce8a (tree 38da3813, +113 -1,
24 changed lines outside tests):

- The limit is 20 s instead of 10 s, so that `qrexec-client` can run into its own connection timeout and
  clean up before the scripts kill it (Gemini 4 Carbon).
- The test for `qvm-sync-clock` answers with a 26-byte date and then stalls. With that answer the test also
  fails when the read is moved back before the wait (GPT 6.3 Astra).
- The test class is marked `skipUnlessGit` and takes its paths from `qubes.tests.in_git`, so the tests are
  skipped instead of failing when they run from the installed package (GPT 6.3 Astra).

Every point is answered in `/srv/lanes/council/RCW2B-1016/round-2/RESPONSES.md`.

## Decision (after round 3)

Round 3 judged cec8ce8a. GPT 6.3 Astra blocked on one point: the tests took the scripts from the checkout the
run was started in. Claude Opus 5.5 blocked on the live run, which had not happened yet. Gemini 4 Neon found
nothing blocking. Commit e92e5710 (tree a77cfdf7, +111 -1, 22 changed lines outside tests):

- The tests load the two scripts from the test module's own location, as `rpc_import.py` does, so they can't
  load a script from another checkout. `skipUnlessGit` stays, because the scripts sit beside the package only
  in a checkout.
- The stubs of the two tests sleep 30 s instead of 2 s, so a slow test machine can't make the stub end before
  the limit does.
- The comment on the limit is one line, and the comment in `qvm-sync-clock` gives the reason for the order:
  the read has no time limit.
- The commit message names the vchan a leftover client holds, and says where the 20 seconds come from in two
  short clauses.

The live run uses a package built from this commit. Every point of round 3 is answered in
`/srv/lanes/council/RCW2B-1016/round-3/RESPONSES.md`.
