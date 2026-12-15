# JQ-IF10: judge for the IF10 queue items

Status: done (13 Dec 2026, 02:16 to 02:40 UTC). Both items were claimed at 02:16 UTC, judged on their own, and resolved. No subagents. Nothing was posted on Matrix.

| Item | Decision | Where |
|---|---|---|
| IF10-6829-pr (new qubes-core-admin PR for qubes-issues#6829) | Held. As written, the patch makes a refused `default_netvm` change knock other running qubes offline, and the published default_netvm script doesn't match its log. A rework is needed before any PR. | `JUDGE-QUEUE/held/IF10-6829-pr.md` |
| IF10-3437-comment ("Affects 4.3" on qubes-issues#3437) | Posted, with the visible trace now taken verbatim from the log. | https://github.com/QubesOS/qubes-issues/issues/3437#issuecomment-7664436710, `JUDGE-QUEUE/done/IF10-3437-comment.md` |

## IF10-6829-pr in short

The independent review said "needs changes", and its main point holds on upstream main d6f47cb4. A `default_netvm` change fires the per-qube netvm pre-set handler in name order, and that handler detaches each running qube's network. The new check can refuse partway through the loop, and nothing then re-attaches the qubes that were already detached. The live proof couldn't show this because no other running default-netvm qube took part. This finding comes from reading the code and was not run. The review's Qube Manager point is wrong on current qubes-manager main (`change_network` catches `QubesException`). The design itself, refusing the change while the stubdomain's vif is in use, is what andrewdavidwong proposed on #10459 and what ben-grande couldn't detect. The record lists five rework steps, the title call `[sec:mid]`, no backport PR, and the core-admin spacing (IF7-9855-pr-v2-spaced holds the next slot at 2026-12-13T20:53Z, and #999 and #1006 have open maintainer reviews).

## For the tracker (not pursued)

In stock code, re-setting `default_netvm` to its current value detaches the running default-netvm qubes and never re-attaches them, because `on_property_reset_netvm` returns early when the value is unchanged. This is from reading the code; the IF10 lane saw it as a libxl detach failure at 01:37:02.

## Files

- `comment-3437-posted.md`: the comment exactly as posted
- `STATUS`
- The queue records live in `JUDGE-QUEUE/held/IF10-6829-pr.md` and `JUDGE-QUEUE/done/IF10-3437-comment.md`.

No git clone was made, since no PR was pushed. The local scratch notes were deleted after these files were copied.
