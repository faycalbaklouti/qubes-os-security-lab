# Plan: QubesOS/qubes-app-linux-usb-proxy#65 after the upstream revert (round 3)

Lane RESUBMIT-CODE-app-linux-usb-proxy-w2. Author: Claude Opus 5.5, picked by the writer gate because Fable 5.2 access is constrained. No code ships. Evidence: EVIDENCE-65.md. Answers to rounds 1 and 2: round-1/RESPONSES.md and round-2/RESPONSES.md.

## Problem
The attachment cache change of #58 broke the attached-device listing on main. It reported each attached device with the frontend qube as its backend. So `qvm-usb ls` showed nothing attached, and `qvm-usb detach` failed. PR #65 fixes the backend lookup in that listing. On 15 Dec at 02:50 UTC marmarek reverted the change on main (9d4e53d). He gave the reason on #58 (https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/58#discussion_r4923444159): "I'm afraid this broke listing attached devices", with an openQA failure. His follow-up (https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/58#discussion_r4923610537) says: "For now I reverted the commit to unbreak main". Neither comment mentions #65 or #11379.

## Facts
- After the revert, the code that lists attached devices is identical as text on main, v4.3.6 and v4.3.8.
- In the end-to-end run of 12 Dec, detach worked on released 4.3.6, and the device was reported with the backend qube. That run didn't use a build of the revert.
- The cache change never reached release4.3 or a version tag.
- GitHub reports #65 as CONFLICTING. A local merge with main conflicts in core3ext.py.
- The #65 test fills the attachment cache directly. It fails before the revert, because of the bug. It also fails after the revert, with 0 devices listed, because main no longer reads that cache.
- Nobody reviewed or commented on #65. On 12 Dec andrewdavidwong assigned #11379 to us and added C: usb proxy, needs diagnosis, pr submitted and affects-4.3. Nobody commented there. The revert names no issue, and #11379 stayed open after it was pushed.
- Another lane of ours (RESUBMIT-ISSUES-qi-4) is rewriting the #11379 body. Its council round 1 blocked, and nothing is queued.

## Options
A. Close #65 unmerged with one short comment that links the revert. Close #11379 as completed with one short comment that links the revert and says no backport is needed. Drop the #11379 body rewrite.
B. Close #65 as in A. Leave #11379 open for the maintainers.
C. Rewrite the #65 test for the reverted code and keep the PR as a test-only change.
D. Leave #65 open until a maintainer says something.
(A2, a pointer for a future cache version, was rejected by every valid critic in round 2: marmarek already told the cache author on #58.)

## Trade-offs
- A: two closing comments. Nothing of ours stays open for a bug main no longer has. Reopening #11379 is one click if marmarek wants it for the cache work. Only maintainers can change labels, so the #11379 comment says in words that no backport is needed.
- B: one closing comment. #11379 stays open and assigned to us, with "pr submitted" pointing at a closed PR. The issue-tracking page says an issue "should be assigned to a person who currently works on it".
- C: a new non-security submission nobody asked for. The user stopped those on 14 Dec, and marmarek's qubes-devel request puts user-reported issues first (http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html). The openQA test TC_20_USBProxy_core3 already caught this regression.
- D: a conflicting PR stays in the review queue and describes a bug main no longer has.

## Maintainers' preference (evidence)
- Moot PRs here are closed unmerged: #42 ("already covered in #39", https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/42) and #23 (https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/23).
- "Being closed as completed means ... a commit containing the relevant work has been pushed" (https://doc.qubes-os.org/en/latest/introduction/issue-tracking.html#resolution). The revert is pushed.

## Execution
1. The prose step writes both comments from FACTS.md. The writer follows the writer gate: Fable 5.2 when it is back, else Fable 5.1, else Opus 5.5, never Gemini.
2. Both texts get a council round with --kind reply.
3. After that round, the writer fills in the disclosure line from the records and runs style-check --kind comment on each text.
4. The orchestrator drops the RESUBMIT-ISSUES-qi-4 rewrite of #11379.
5. Right before acting, the judge re-reads #65, #11379 and main. It holds if either item is closed, has any comment or review from any account, or has other labels or another assignee than EVIDENCE-65.md records. It also holds if main lacks the revert or has a new cache change.
6. The judge posts the #65 comment and closes #65, then posts the #11379 comment and closes it as completed. Nothing is posted on #58.

## Choice
A.
