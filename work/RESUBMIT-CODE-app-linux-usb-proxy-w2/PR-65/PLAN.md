# Plan: QubesOS/qubes-app-linux-usb-proxy#65 after the upstream revert (round 2)

Lane RESUBMIT-CODE-app-linux-usb-proxy-w2. Author: Claude Opus 5.5, picked by the writer gate because Fable 5.2 access is constrained. No code ships. Evidence is in EVIDENCE-65.md. Round 1 answers are in round-1/RESPONSES.md.

## Problem
Commit fbe494a2 ("Query attachments from cache", merged on 10 Dec with #58) broke the attached-device listing on main. Devices came back with the frontend qube as their backend. So `qvm-usb ls` showed nothing attached and `qvm-usb detach` failed. PR #65 fixes that line. On 15 Dec at 02:50 UTC marmarek reverted fbe494a2 (9d4e53d). His comments on #58 say why: "I'm afraid this broke listing attached devices", with an openQA failure, and "For now I reverted the commit to unbreak main" (https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/58#discussion_r4923444159, #discussion_r4923610537). They don't mention #65 or #11379.

## Facts
- After the revert, the two functions that list attached devices are identical as text on main, v4.3.6 and v4.3.8.
- In the end-to-end run of 12 Dec, detach worked on released 4.3.6 and the device was reported with the backend qube. That run didn't use a build of 9d4e53d.
- fbe494a2 is in no version tag and not on release4.3. The cache change never reached a release branch or tag.
- GitHub reports #65 as CONFLICTING. A local merge with main conflicts in core3ext.py.
- The test in #65 fills the attachment cache directly. It fails on main before the revert (the bug) and after it (0 devices listed), because main no longer reads that cache.
- Nobody reviewed or commented on #65. On #11379, andrewdavidwong assigned us and added C: usb proxy, needs diagnosis, pr submitted and affects-4.3 on 12 Dec. No maintainer comment. The revert names no issue, so #11379 won't close by itself.
- Another lane of ours (RESUBMIT-ISSUES-qi-4) is rewriting the #11379 body. Its council round 1 blocked, and nothing is queued.

## Options
A. Close #65 unmerged with one short comment linking the revert. Close #11379 as completed with one short comment linking the revert and saying no release had the bug. Drop the #11379 body rewrite.
A2. As A, plus one clause on #65 that a cache version needs the backend taken from the cache key, as this diff does.
B. Close #65 as in A. Leave #11379 open for the maintainers.
C. Rewrite the #65 test for the reverted code path and keep the PR as a test-only change.
D. Leave #65 open until a maintainer says something.

## Trade-offs
- A: two short notifications. Nothing of ours stays open for a bug main no longer has. If marmarek wants #11379 open for the cache work, reopening is one click.
- A2: may save ben-grande a step if he brings the cache back. But nobody asked, and marmarek already pinged him on #58 with the diagnosis.
- B: one notification. #11379 stays open, assigned to us, with "pr submitted" pointing at a closed PR. The issue-tracking page says an issue "should be assigned to a person who currently works on it".
- C: a new non-security submission nobody asked for (user decision of 14 Dec, C0.2, C0.4). The openQA test TC_20_USBProxy_core3 already caught this regression on #58.
- D: a conflicting PR stays in the review queue and describes a bug main no longer has (ben: "Less PRs, but more quality").

## Maintainers' preference (evidence)
- Moot PRs here are closed unmerged: #42 ("already covered in #39", https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/42) and #23 (https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/23).
- "Being closed as completed means ... a commit containing the relevant work has been pushed" (https://doc.qubes-os.org/en/latest/introduction/issue-tracking.html#resolution). 9d4e53d is pushed.
- marmarek reverted the cache change while #65 was open, for the openQA failure he named on #58.

## Execution
1. The prose step (Claude Opus 5.5 or Fable 5.1 while Fable 5.2 is constrained, never Gemini) writes both comments from FACTS.md. Each leads with the decision, links the revert by full URL and ends with `Written with AI assistance (<steps and models>).`
2. Both texts get a council round with --kind reply and style-check --kind comment.
3. Right before acting, the judge re-reads #65, #11379 and main. If a maintainer wrote anything, relabelled or reopened, or main has a re-landed cache, it holds the item.
4. No comment on #58. The orchestrator drops the RESUBMIT-ISSUES-qi-4 rewrite of #11379 before the judge closes it.

## Choice
A. A2 only if the council shows the maintainers would want the pointer.
