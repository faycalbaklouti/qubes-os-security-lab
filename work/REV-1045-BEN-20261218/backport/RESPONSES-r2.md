# RESPONSES, council REV-1045-BEN-20261218-backport round 2 (shape, tree d10aaec10af5596d5fa61b68bae5a9931191452a)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (actual gpt-6.3-astra). VERDICT: shrink, 3 blocking.
Outcome: the branch is held as the faithful backport; it is not shrunk. All three blocking points are defects of the
upstream code on main, shown below on main's own files as well. Removing ben's hunks on release4.3 only would make the
stable branch diverge from main in his design without his decision, so each point goes to ben with its evidence instead
(C3.8 c), and the reply on #1045 tells him about the hang. No round 3: the tree is not going to be sent, so there is
nothing for a clean round to approve; the open points are recorded in SUMMARY.md and STATUS.

## Blocking

1. _domain_stopped_coro() awaiting the cancelled start (the outside-destroy hang). Accepted as the cause to report;
   not removed on the branch. Reproduced on the built package (S2 on K: "Cancelling domain startup", then no answer for
   150 s; the disposable stays listed until qubesd restarts). Two scratch builds, never for submission, test the critic's
   removal and the release4.3-only part of the cycle: K3 leaves out the handler's cancel_start(), KN leaves out the wait
   in _delete_domain() from our #1005 follow-up. Results (S2 twice each, session 3): KN hangs both times (qvm-run rc 124
   after 150 s; the disposable leaves the list but keeps its three snapshot volumes), so the release4.3-only wait is not
   the cause and the cycle also runs through remove_from_disk() as on main. K3 fails at once and removes the disposable
   both times, as signed 4.3.55 does; kill and shutdown during a start still cancel it there (S3). So the critic's
   removal works on 4.3. It stays out of the branch because it changes one hunk of ben's "Cancel startup on request for
   domain to stop" on the stable branch only; the reply on #1045 reports both builds and leaves the choice to ben.
2. Abort after a handled QubesException (0124bd1b). Accepted; reproduced. scripts/exc_reply_check.py drives the real
   QubesDaemonProtocol over a socketpair with a handler that raises QubesException. release4.3 delivers every byte in all
   cases; the branch and main (fb2b66d8) deliver 8064 of 32787 bytes with 4 KiB buffers, and 219264 bytes of a 256 KiB or
   1 MiB message with default buffers, without the final NUL. A 32 KiB message with default buffers arrives whole.
   The exception path calls close() and returns, and the new finally: then calls abort(), which drops what close() had
   still queued. Same code on main, so it goes to ben; not changed here.
3. async_shield() returns before the shielded task finishes after a cancel. Accepted; reproduced (in-process check,
   unit/async_shield-order-check.txt); the helper is identical on main. No removal-only fix exists, as the critic says.
   Recorded for ben.

## Non-blocking

- Minimum scope: agreed that the set does more than the cleanup race needs; #1045 is the minimal fix, this branch is
  ben's preferred set and stays offline.
- State ownership, repeated cleanup, other behaviour changes: taken as observations; they match the plan.
- Tests to shrink (TC_40 control test and prints, test_001 and test_004 not checking order): not trimmed, they are
  ben's tests carried as is; the ordering gap is point 3.
- Behaviour tests to retain: kept. The integration tests in basic.py and dispvm.py were not run (qubesd must stop on a
  shared host); the live scenarios cover the same paths.
