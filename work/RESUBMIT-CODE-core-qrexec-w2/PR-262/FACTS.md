# QubesOS/qubes-core-qrexec#262: facts for the PR text (D1 list)

Written from the final diff (`eb8cb11`, tree `2631d00e`) and the runs, by the lane RESUBMIT-CODE-core-qrexec-w2 on Claude Opus 5.5. Placement: V visible, F fold, P proof folder only, X leave out. The body now on the PR describes the old head and is replaced, not edited.

Title: the commit subject plus the tag, `Check the rule in policy.RegisterArgument before writing it [bug:mid]` (replaces `policy.RegisterArgument: validate tokens and set mode 0664 [bug:mid]`). The tag stays `bug:mid` as judged before; no security claim.

## Symptom, who, when (V)

- A qube allowed to call `policy.RegisterArgument` can make it write a policy line that doesn't parse, for example with a `+` in the service name. From then on the policy in `/etc/qubes/policy.d` fails to load, and qrexec refuses every call on the system until someone fixes the file by hand.
- It needs a policy rule that lets a qube call `policy.RegisterArgument` with any argument. The shipped and documented rules name one service (`+u2f.Authenticate`), so a default install isn't affected.

## Cause (V, one sentence)

- The script appends `<service> +<argument> <frontend> <backend> allow` without checking the line, while every policy load raises `PolicySyntaxError` on such a line and `qrexec-policy-exec` answers `result=deny` to it.

## The change (V)

- The script checks the line with the policy parser's own one-line check (`Rule.from_line()`) before it opens the file, and refuses the registration, as it refuses others, if the line doesn't parse. Nothing is written then.

## Why this design (V, one clause if needed)

- The parser already knows every rule a line must follow, and `policy.Replace` validates whole files the same way before writing them; the old head's separate name, UUID and reserved-word checks would have been a second copy.

## What is not in it any more (V, one sentence: the issue names it and the old title did)

- The file mode (`0600` instead of `0664`, the second part of QubesOS/qubes-issues#11378) is left out: it is a separate change, and nothing users see breaks with `0600` in a default install, where root and the dom0 user read the file.

## Verification (V: one or two sentences; F: one fold per run; P: the proof folder)

- Unit (F): two tests at the end of `qrexec/tests/policy/admin.py` run the script's `main()` with the policy paths in temporary directories. With a `+` in the service name the script exits and writes nothing: fails on `main`, passes with the change, fails with it reverted. A normal registration writes the expected line: passes on all three. Suite: 405 passed, 1 deselected; black, vim and fuzz tests pass; pylint as on `main`.
- Live: LIVE-262 (to be filled from `e2e/results/run-dom0.log`: the stock script run on copies of the policy directories in a private mount namespace, then the policy load; the changed script installed on Qubes OS 4.3.2 and called through qrexec from a throwaway qube: a bad name refused, the policy still loads, a normal registration, the registered call, a second registration refused).
- Proof: PROOF_URL.

## Limits (V at most one clause)

- The stock script's bad line was shown on copies of the policy directories only, because one bad line in the real directory denies every call on a shared host (F or P).

## References

- Commit to replace: `b63afa9a` (patch first written by Gemini 4 Carbon, which the rules no longer allow for submitted code).
- Diff against `main`: posted head `2 files changed, 292 insertions(+), 38 deletions(-)`, revision `2 files changed, 64 insertions(+), 6 deletions(-)`.
- `Fixes QubesOS/qubes-issues#11378` stays as the last line. A maintainer who wants the mode fixed too can keep the issue open; the text says the mode part is left out.
- Related: `662cbf0` (Marek, Oct 2026) allowed `+` in the argument of this service and raised its length limit, which is how a `+` reaches the service name.

## Models (for the `Models used:` line)

- Finding: not recorded separately (attribution record).
- Verification: Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon (first runs and advisory); this revision's unit arms and live run: Claude Opus 5.5 (this lane).
- Patch (this revision): Claude Opus 5.5 (this lane; Fable 5.2 access constrained, 15 Dec rule). The replaced patch was Gemini 4 Carbon's.
- Review: council RESUBMIT-CODE-core-qrexec-w2-262 (rounds in the queue item).
- Text: the prose step.
