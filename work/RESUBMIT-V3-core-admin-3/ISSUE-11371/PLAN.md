# PLAN: QubesOS/qubes-issues#11371, kind change to [sec:low] (in-place edit of our open issue)

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-16T08:15Z (Claude Opus 5.5)

Problem: our fix PR QubesOS/qubes-core-admin#1014 now carries `[sec:low]`. That tag comes from the live run of 14 Dec: a qube set as the system default GUI qube, with the shipped form of the GUI policy's `admin.vm.List` grant, could list a disposable whose template used dom0's GUI. With the fix, the same call was refused (proof 1014-r2, cases 3 and 4). The issue still reads `[bug:mid]` with a functional Brief summary. The pre-judge held the PR until the issue carries the same tag and the grounds (D4.1a: an issue and its fix PRs share the tag; D4.9: a kind change edits the body too).

Another lane (RESUBMIT-V3-ISSUES-qi-6) has a council-clean edit of this issue in pre-judge, tagged `[bug:mid]`. It makes no policy claim because the orchestrator decided at 04:26Z: "no policy consequence that no run showed". The 14 Dec run does show one, on the proof page the PR links.

## Options
1. Start from the qi-6 round-4 body (already clean) and change only what the kind change needs: the title tag becomes `[sec:low]`; the Brief summary opens with the security grounds (attacker, what they control, boundary, opt-in precondition, what was shown, on what); Additional information gets one sentence and one plain fold with the decisive before and after lines of case 3, linked to the 1014-r2 proof page; the disclosure also says the policy test ran. Steps, Expected and Actual stay as they are.
2. Rewrite the whole body with prose_writer.py from a new fact sheet. That throws away a round-4-clean text to change a few lines.
3. Change the PR back to `[bug:mid]`. That goes against the demonstrated result and plan round 2 of the PR (D4.1a).

## Trade-offs
- 1: smallest change, and the PR and issue agree. Its Steps reproduce the tag bug, not the policy case. The grounds sentence and the fold carry the policy case, with the full setup on the linked page.
- 2: more churn and more council rounds for the same result.
- 3: tags below demonstrated impact.

## Maintainers' preference (evidence)
- ben, 12 Dec: when a PR exists, it carries the explanation and the issue stays short. So: one grounds sentence and one fold, no second set of steps.
- marmarek, 15 Dec: concise, for the package maintainer.
- QSB Impact form (D4.1): the attacker is the subject, and the claim is only what was shown. The PR body's council-clean wording is reused so both items say the same thing.

## Coordination
Two in-place edits of one issue race: whichever goes last wins. The queue item asks the orchestrator to hold the qi-6 item `RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371` and send this one, or the other way round, and to release PR #1014 only with a `[sec:low]` issue. Overriding the 04:26Z decision is the orchestrator's call. This item supplies the run that decision asked for.

Choice: option 1.
