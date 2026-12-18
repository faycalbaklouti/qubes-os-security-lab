# RESPONSES, council REV-1045-BEN-20261218-backport round 1 (plan, QubesOS/qubes-core-admin)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra (actual gpt-6.3-astra). RESULT: blocking (4 points).
Evidence below is from this lane's runs on 18 Dec (bare-metal amd1bm, Qubes OS 4.3.2, KSM off, only dom0 running when the
session started; container unit runs on aws2).

## Blocking

1. Outside destroy as a release gate. Accepted. S2 (domain destroyed with xl while qvm-run --dispvm starts it, 150 s bound)
   ran on signed 4.3.55 (B), on this branch (K) and on #1045 (C2). Result on K: "Cancelling domain startup" at
   11:25:56.733, then nothing; qvm-run rc 124 after 150 s; the disposable stayed listed until qubesd was restarted.
   Signed 4.3.55 fails at once with the qrexec error and removes the disposable. So the gate fails: the backport is held,
   not ready. A scratch build without the release4.3-only wait in _delete_domain() (KN, from #1005's follow-up 5e6c1d25)
   runs the same case twice, to tell whether the hang comes from that wait or from the domain-stopped handler awaiting the
   cancelled start (main's design). main itself is not installed on the shared 4.3 host: a 4.4 development qubesd would
   rewrite qubes.xml there, and the 4.3 package may not load it back. No fix is written for the hang: it changes ben's
   cancellation design, which belongs on main first (C3.8 c), and the reply on #1045 tells ben.
2. async_shield ordering. Accepted as a check, not as a change. Deterministic in-process check on the branch tree
   (scripts/shield_order_check.py, no sleeps; events gate each step): with the caller cancelled while the first shielded
   call runs, the second call starts and finishes and the caller returns while the first is still running. The helper
   text is identical on main (extracted and diffed). So ordering after a cancel is not guaranteed, on main as on the
   backport. Recorded on the proof page as behaviour carried over from main; no test is added that fails on main too, and
   the helper is not changed (ben's design, C3.8 c).
3. Test for the transport prerequisite. Accepted. New commit of ours at the end of the series:
   "tests: check that a cancelled call closes the connection" (qubes/tests/api.py, TC_00_QubesDaemonProtocol,
   test_011, one fixture method mgmt.cancelled beside mgmt.exception, 13 lines, no sleeps: the client read either sees EOF
   or times out after 1 s). Three arms in the test container: release4.3 + the test only: FAIL (TimeoutError); the full
   series: ok; the full series with 0124bd1b reverted: FAIL (TimeoutError).
4. Acceptance criteria for storage and the net qube. Accepted. Two scenarios added (session 2, B, K2 and C2): S10 records
   the volume names after a kill or shutdown during an early start, after halting, and after the next start and shutdown;
   S9 starts two clients of a halted net qube, kills the first while the net qube activates, and checks the net qube, the
   second client and qrexec to both. The hold policy is taken: any new 4.3 regression holds the backport, even if main
   shares it.

## Non-blocking

- Scope and ownership: taken (offline, ben's commits as is, prerequisite first).
- Keep 5e6c1d25: taken for the branch. KN only tests whether its wait is part of the hang; KN is not a candidate.
- Logging commits left out: taken.
- Release adaptations: taken. Lint per commit recorded: black clean at every commit; pylint fails at commits 2-4 on
  too-many-lines (3020/3000) and at commit 5 also on inconsistent-return-statements, and passes from our adjustment commit
  on. This is the conflict between keeping ben's commits as is (his request on #1005) and C4.7; the unit suite passes the
  same at every commit (34 failures on release4.3 in this container, none new).
- Evidence: taken except the integration tests in basic.py and dispvm.py. They need qubesd stopped, and on a shared host
  another lane's Admin API calls then reach the test process (incident of 17 Dec on perf2bm). No exclusive machine; the
  live scenarios cover the same paths. Said in the proof page.
- Wording (W4/T7, S1/T1, W8/T7, W9/S6, W1/W9): taken in PLAN.md; line count corrected to 81 added and 24 removed
  production lines (105 changed) for the six commits before our test.

git diff --shortstat origin/release4.3..HEAD: before this round 7 files changed, 282 insertions(+), 28 deletions(-);
after (test commit added) 8 files changed, 295 insertions(+), 28 deletions(-). The growth is the test the critic asked
for (point 3).
