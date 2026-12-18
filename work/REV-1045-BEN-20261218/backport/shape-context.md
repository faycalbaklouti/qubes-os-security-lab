# Context for the shape review of the release4.3 backport (round 2)

The artifact is the whole series as git format-patch output: /srv/lanes/REV-1045-BEN-20261218/work/backport/series.patch
Upstream commits on main, for an interdiff with the five cherry-picks: /srv/lanes/REV-1045-BEN-20261218/work/backport/upstream.patch
(0124bd1b from #751; 9bb1f6d8, 0be71ade, eac5a540, 4baafb2b from #867.)

base origin/release4.3 d092db8bd99f77b08eefa6e63e39b3313c26db34
head r43-cancel-start-backport ecdd53a7a86652e4b6fc5c9f0609eab6ecd00186
tree d10aaec10af5596d5fa61b68bae5a9931191452a
commits:
  27fd033b Ben Grande | Clean return logic on transport success or failure
  cc245ae3 Ben Grande | Cancel startup on request for domain to stop
  b53aae97 Ben Grande | Shield start cleanup from cancellation
  6228f6f7 Ben Grande | Add tests for async_shield
  3a938a7a Ben Grande | Skip halted exception on kill if cancelled start
  a5dfe9a8 faycalbaklouti | Adjust the startup cancellation backport for pylint
  ecdd53a7 faycalbaklouti | tests: check that a cancelled call closes the connection


The five cherry-picks change the same +/- lines as upstream, except two context adaptations, each named in a bracketed
line of its commit message: release4.3 has no notify_failed_startup(), so the shield wraps its inline domain-start-failed
calls; Any is imported in qubesvm.py by 0be71ade and dropped again by eac5a540 (as on main, where it moves to qubes.utils).
Our two commits: the pylint adjustment (main has both lines the same way) and the transport test the round-1 critic asked
for. The branch is held: the outside-destroy gate fails (see the plan). The shape review is about the tree as it stands.

## Mechanical shape check (style-check --kind shape)
INFO tree: d10aaec10af5596d5fa61b68bae5a9931191452a (record this hash with the shape review; push only this tree)
WARN size: 105 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 153 test code lines for 51 non-test lines
WARN test-copy: qubes/tests/api.py:277-283 written 7 times; use the module's fixture or one helper (C4.3)
WARN test-copy: qubes/tests/integ/dispvm.py:640-644 written 3 times; use the module's fixture or one helper (C4.3)
WARN same-stmt: qubes/vm/qubesvm.py:1437 `await qubes.utils.async_shield(` written 3 or more times (C3.7)
WARN same-stmt: qubes/vm/qubesvm.py:1459 `await qubes.utils.async_shield(` written 3 or more times (C3.7)
WARN same-stmt: qubes/vm/qubesvm.py:1503 `await qubes.utils.async_shield(` written 3 or more times (C3.7)
WARN same-stmt: qubes/vm/qubesvm.py:1548 `await qubes.utils.async_shield(` written 3 or more times (C3.7)
WARN old-tests: 4 lines removed from existing test files; say why in one sentence
INFO review-gap: 1.1 h after the last review by another person (no fixed wait, C6.2)
result: 0 failures, 8 warnings


## Plan (revised after round 1)
# PLAN: backport of the startup cancellation from #867 to release4.3 (offline, for ben's preferred option)

Problem. With #1045, cleanup() waits for a disposable's whole start before it removes it. ben prefers backporting the
commits that make cleanup, kill and start work together (comment on QubesOS/qubes-core-admin#1045, 18 Dec:
https://github.com/QubesOS/qubes-core-admin/pull/1045#issuecomment-7837680261). This branch is that backport. It is not
queued; the orchestrator queues it only if ben and Marek ask for it.

What release4.3 lacks (#867's merge 42db3060 against release4.3 d092db8b, by cherry-pick line and subject):
- cancellation: 9bb1f6d8, 0be71ade, eac5a540 (moves async_shield() to qubes.utils), 4baafb2b
- logging only: 67306cc8, ec707d46, 9e826513, a06632d3
- prerequisite outside #867: 0124bd1b from #751 (main only). Without it a cancelled admin.vm.Start handler neither answers
  nor closes the connection, so qvm-start hangs.
Already on release4.3: 472d3762 and 4a97c1bf (via #1005), 5e0a84c8 and bfee044f.

Options.
A. Keep #1005 as merged; cherry-pick -x 0124bd1b, 9bb1f6d8, 0be71ade, eac5a540, 4baafb2b; two commits of ours on top:
   the pylint adjustment (too-many-lines disable and "return None" in shutdown(), as main has them) and a test that a
   cancelled call closes the connection. release4.3 has no notify_failed_startup(), so its inline domain-start-failed
   calls get the shield (one bracketed line in two commits). 81 production lines added and 24 removed, 13 test lines ours.
B. As A, but revert our #1005 follow-up 5e6c1d25 first. It keeps cleanup(force=), makes _delete_domain() wait for pending
   domain-stopped handling and re-raises a failed start of an unlisted disposable; reverting it reopens that race.
C. As A plus the four logging commits: more to review for no behaviour change.

Recommendation: A. ben wants the set backported and, on #1005, his commits "included as is, and then a separate commit
made on top of it with your changes" (https://github.com/QubesOS/qubes-core-admin/pull/1005). Marek cherry-picks main
fixes with -x (repository guide, section 4). Neither establishes Marek's approval of this exact subset.

Release gates (any new 4.3 regression holds the branch, even if main shares it):
1. Outside destroy of a starting disposable must not hang (S2, B vs branch vs #1045, 150 s bound).
2. Kill or shutdown during a start: qvm-start must answer; volumes after the cancel, after halting and after the next
   start and shutdown (S3, S10).
3. A second client of the net qube that a killed client was starting (S9).
4. Unit tests at every commit; the new transport test fails without 0124bd1b; async_shield ordering after a cancel
   (in-process check, recorded as carried over from main).
Not run: the integration tests in basic.py and dispvm.py (qubesd must stop; shared host), main on 4.3.

Result so far: gate 1 fails. On the branch, qvm-run got no answer within 150 s and the disposable stayed listed until
qubesd restarted; signed 4.3.55 failed at once and removed it. A scratch build without the release4.3-only wait in
_delete_domain() (KN) tells whether that wait or the domain-stopped handler awaiting the cancelled start causes it.

Decision: A, held on gate 1. No fix for the hang here: it changes ben's cancellation design, which belongs on main first.


## Round 1 responses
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

