# RESPONSES, council RESUBMIT-V3-core-admin-linux-PR-250 round 1 (plan), author Claude Opus 5.5

## BLOCKING

1. Submission basis / ben's quote. Accepted in part. The quote is corrected: ben prefers revisions to reviewed
   PRs over new PRs (msg06014); #250 has no human review, so that steer is not the basis. The basis is the user's
   rule of 16 Dec for this rework ("we want all already submitted brought to the same standard, no pacing on
   that"): #250 is already open, and the lane's task is to bring it to the 15 Dec standard. This is not a new
   submission, so C0.2 (new non-security work goes to user reports) does not gate it. What we owe the
   maintainers is a smaller and correct PR (commit 2 and its wrong issue line removed) rather than the posted one.
   Option C (close) stays open to the judge and is named in the queue item's notes; my recommendation is B, because
   commit 1 validates qube output where it enters dom0 (guide §2 "Input from qubes") and the failure was shown live.
2. Test results per revision. Accepted. PLAN.md now names the trees (main 3cddca7, fix 93c3df3, fix+test 31671ae)
   and the three arms (test on main fails, passes on 31671ae, fails with the fix reverted); results go to
   ci-run.log from the CI image. The end-to-end proof is reused from lane RESUBMIT-CODE-core-admin-linux (15 Dec,
   bare-metal Qubes OS 4.3.2, RPM-built vmupdate, arms main / commit / main again, terminal bars and
   --just-print-progress, normal 25/50/75/100 regression): the file it tested, vmupdate/qube_connection.py, has the
   same blob (0533158) as this branch, and vmupdate/ on main 3cddca7 equals the tested base 2532b67 except one new
   unrelated test file, so the tested code is the code that ships. --no-progress does not use _collect_stderr()
   (only _run_command_and_actively_report_progress() calls it), so it is unaffected. The GUI window itself was not
   run; its line handler was, on the captured output: stated as a limit.
3. Editorial plan. Accepted. Visible: the symptom (terminal run stops on nan; GUI handler raises on inf; a line of
   only spaces reports the update as an error), the cause in one sentence, the change. Bold Testing and
   verification fold: where it ran, before/after, normal-use check, untested scope (GUI window, dom0 path), proof
   link. Plain folds below: decisive lines of main and of the commit, CI per tree. Then the disclosure sentence.
   Left out: the OOM issue, performance, revision history.

## NON-BLOCKING

- Remove commit 2, keep the tracker note: accepted (option B).
- Validation stays in _collect_stderr(): accepted, as planned.
- Single conversion, no helper: accepted, as planned.
- "a blank line": accepted; the texts say "a line of only spaces".
- One parametrized test through run_entrypoint(): accepted; it covers endpoints 0 and 100, fractional and prefixed
  values, nan/inf/-Infinity/1e999/out of range, a line of spaces and other text, and a line after 100 ("7" is text).
- Commit layout: accepted; no trailers, no issue line. Signing is the judge's step.
- Priority wording: accepted; the texts say malformed progress output from a qube can interrupt the updater and no
  isolation breach was shown. Kind bug, priority low (DoS only, needs a broken or compromised template; dom0's own
  AdminVM path goes through the same collector but dom0's output is trusted).
