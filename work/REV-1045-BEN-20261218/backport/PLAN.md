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
