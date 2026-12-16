# PLAN: QubesOS/qubes-issues#11371 (in-place edit of our open issue)

Problem: when a disposable template's `guivm` or `audiovm` differs from the system default, a disposable made from it gets the default's `guivm-*`/`audiovm-*` tags as well as its template's, so policy rules written for the default GUI or audio qube's tag match it too. The current body says "instead of" (the runs show "as well as"), states a policy consequence for `admin-local-rwx` that no run showed, puts the cause under Actual behavior, and folds two long traces, one from an unrelated issue.

Our open PR QubesOS/qubes-core-admin#1014 carries the fix. I re-ran the steps as written on stock Qubes OS 4.3.2 (qubes-core-dom0 4.3.53) on 16 Dec with three throwaway qubes that never start; the run log goes on a new proof page. The #1014 proof page has the bare-metal before/after run.

## Options
1. Pointer issue: six headings; steps with neutral names (`gui-test`, `test-dvm`, `test-disp`) exactly as run; Expected/Actual as observations with the `qvm-tags` output; one cause permalink (the `domain-init` handler in qubes/ext/gui.py at v4.3.53); PR link; proof links. No fold, since the decisive five lines fit under Actual.
2. As 1 plus a fold with the whole 16 Dec run log.
3. Keep the body, fix "instead of" and the disclosure.

## Trade-offs
- 1: short and exact; the full log is one click away on the proof page.
- 2: repeats the steps and output already visible.
- 3: keeps a claim (admin-local-rwx) no run showed and a fold that belongs to #11372.

## Maintainers' preference (evidence)
- ben, 12 Dec: when a PR exists it carries the explanation; the issue stays short.
- marmarek, 15 Dec: concise, for the package maintainer.
- D3.10 asks for a ben mention only on new issues; this one is already open, so no mention (brief: don't add mentions to open issues).

Choice (before round 1): option 1. Title changes: drop "DispVM" (code term) and state the symptom: `Disposables get the default GUI and audio qube tags when their template uses other ones [bug:mid]`. Tag unchanged.

## Decision after round 1 (Claude Opus 5.5, 16 Dec)

Option 1 plus one short fold with the 16 Dec run's commands and output. No policy consequence. Title: `Disposables get extra tags for the default GUI and audio qube [bug:mid]`.
Round 1 (GPT 6.3 Astra) and its answers: /srv/lanes/council/RESUBMIT-V3-ISSUES-qi-6-qubes-issues-11371/round-1/RESPONSES.md
