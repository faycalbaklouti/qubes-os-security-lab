# Facts for a PR description (draft, not queued): the release4.3 backport of the startup cancellation

Target: QubesOS/qubes-core-admin, base release4.3 (4.3.55, d092db8b). Readers: marmarek (merges release4.3) and
ben-grande (author of the commits). It would replace our PR #1045, which ben reviewed:
https://github.com/QubesOS/qubes-core-admin/pull/1045#issuecomment-7837680261 ("I'd prefer them to be backported").

## Visible text (what and why, for the package maintainer)

- What breaks on release4.3 today (qubes-core-dom0 4.3.55): when the preload maximum drops while a preload is still
  starting, qubesd removes the preload from its list but the start goes on, so the qube runs untracked and its volumes
  stay. openQA system_tests_dispvm fails from test_016_preload_race_less on. #1005 brought this: it took "Skip cleanup of
  named disposables" from #867 without the commits that make kill() cancel a start in progress.
- What this does: backports those commits with cherry-pick -x: "Cancel startup on request for domain to stop",
  "Shield start cleanup from cancellation", "Add tests for async_shield", "Skip halted exception on kill if cancelled
  start" (all #867), plus "Clean return logic on transport success or failure" from #751, which they need on release4.3:
  without it, a cancelled admin.vm.Start call is never answered. Two commits of ours on top: the two pylint lines main
  has, and a test that a cancelled call closes the connection. A dropped preload now goes away in under a second.
- Behaviour change beyond the fix: kill or shutdown during a start cancels it, and qvm-start fails at once with "Got empty
  response from qubesd" (4.3.55 let the start complete).
- The limitation that changes the merge decision (keep it visible): if a disposable's domain is destroyed from outside
  while it starts (xl destroy during qvm-run --dispvm), qvm-run gets no answer and the disposable stays listed even
  after a qubesd restart. 4.3.55 fails at once and removes it. The domain-stopped handler waits for the cancelled start
  while holding the lock the start's cleanup needs. A test build without that handler's cancel_start() behaves like
  4.3.55 here; main probably has the same hang (not run).

## Testing and verification fold (short plain paragraphs)

Bare-metal Qubes OS 4.3.2 (AMD CPU, Xen 4.19.6-9), packages built as shipped: signed 4.3.55 from current-testing, this
branch, and #1045. Preload dropped while listed, starting, activating or waiting for its net qube: 4.3.55 left it running
untracked in the net qube case (twice), this branch removed it in 0.2 to 0.7 s, #1045 after the start (5.6 to 17.7 s).
Outside destroy: hangs with this branch (see above). Kill and shutdown during a start, a late start failure, a net qube
with two clients, plain, named and failing disposables, app qube start and shutdown: as described, nothing left behind.
Unit tests: the same 34 failures as release4.3 in the container at every commit, none new; the new test fails without
0124bd1b and passes with it. Not run: the integration tests in basic.py and dispvm.py (qubesd must stop on a shared
machine), main. Proof: PROOF_URL

## Trace folds (decisive lines only, plain summaries)

1. Preload dropped while it waits for its net qube, signed 4.3.55 vs this branch:
   4.3.55:  "S8.1 disp2292 gone from xl list and qvm-ls within 60 s: no" / "disp2292: xl=1 qvm-ls=0 lvs=3 state=" /
            "S8.1 volumes left: vm-disp2292-private-snap vm-disp2292-root-snap vm-disp2292-volatile"
   branch:  "vm.disp9496: Cancelling domain startup" / "S8.1 disp9496 gone from xl list and qvm-ls within 60 s: yes" /
            "S8.1 volumes left:" (empty)
2. Outside destroy with this branch:
   "S2 new domain 'disp3556' activated, destroying it with xl" / "vm.disp3556: Cancelling domain startup" /
   "S2 qvm-run output: S2 qvm-run rc=124" (150 s limit) / "disp3556: xl=0 qvm-ls=1 lvs=0 state=Halted" (after a qubesd restart)
3. Unit test arms for test_011_call_cancelled_closes_connection: release4.3 + the test only: FAIL (no EOF within 1 s);
   the branch: ok; the branch with 0124bd1b reverted: FAIL.

## Trailer

Written with AI assistance: AI models backported the commits, ran the tests on a bare-metal Qubes OS 4.3.2 machine and wrote this text, with no check by hand (backport, tests and text by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
