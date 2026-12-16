# Responses to plan round 1 (RESUBMIT-V3-core-admin-3-issue-11371), critic GPT 6.3 Astra

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3).

## Blocking

1. Two test configurations. Accepted. The steps are introduced with "To reproduce the extra tags alone:" and stay as they ran on stock 4.3.53 (16 Dec, qi-6 proof). The Brief summary names the policy setup in a few words: an ordinary qube as system default GUI qube, with the shipped rule. The fold labels the policy lines as packages built from `main` with and without #1014 on a Qubes OS 4.3.2 dom0 in KVM (proof 1014-r2, runs 1 and 2, same boot_id ab8a79d7). The bare-metal sentence about the PR stays as qi-6 wrote it. Its link goes to the earlier 1014 proof page (127a77bc), which holds that bare-metal run, and qi-6's council kept it through four rounds.
2. One fold. Accepted. The body has a single plain fold, "Runs on R4.3.2", in two labelled parts: the tag steps on stock 4.3.53, then case 3 without and with the fix. Both proof links stay.

## Non-blocking

1. Name the shipped rule by link. Accepted: "the rule that the GUI domain setup ships", linked to template-gui.jinja#L40 at e0836d54.
2. "could list" is vague. Accepted: "read the class, state and UUID of a disposable" (the answer line in the log shows exactly that), for a named target.
3. Title. Accepted in part. The title names the cause and its effect in a few words: "Disposables get the default GUI and audio qube's tags, which policy rules match [sec:low]". The qubes-issues form has no component prefix (agent decision of 14 Dec).
4. Keep headings, Expected/Actual, cause, PR link; identify case 3 from raw logs. Done. 01-base.log line 21-22 (disp4124, answered) and 02-with-commit.log line 21-22 (disp3149, refused) are both under "--- case 3".
5. Maintainer-preference links. Noted for the record. The ben and marmarek quotes come from the workspace rules (qubes-public chat 12 Dec and the status room 15 Dec), which have no public permalink. The disclosure stays one sentence, last, and now also says the policy test ran. The per-step model table on the proof page is written by the pipeline from the item's `models` field before the pre-judge (brief).
6. Coordination. Accepted: the queue item's notes ask the orchestrator to pick this edit, hold RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371, check the live body (no comments yet, snapshot 07:20Z, so no quoted text), change title and body in one edit, and release PR #1014 only after that.

Choice: option 1 with these corrections.
