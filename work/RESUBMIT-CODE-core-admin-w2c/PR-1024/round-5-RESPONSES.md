# Responses, round 5 (shape), QubesOS/qubes-core-admin#1024

Author of the code: anthropic/claude-fable-5-2 (both commits, 14 Dec). These answers were written by
anthropic/claude-opus-5-5 on 15 Dec, the lane's writer while Fable 5.2 is unavailable. Nothing in the
tree or in the commit messages changed after the round.

This round reran the shape review of round 4, which ended with no valid critique (four empty answers
during the provider outage of 14 Dec, 22:00 to 22:20 UTC). Shape reviewers: openai/gpt-6.3-astra
(G, ship), ai-gateway/gemini/gemini-4-neon (N, ship), anthropic/claude-opus-5-5 (O, ship). Each
session ran on its own model (SUMMARY.md, "actual"). RESULT: clean, no blocking point, nothing to
delete. G and N are of other families than the one that wrote the code.

Reviewed tree: 250e367ed3c8a4e22a6cd2415d6bbb89cc84184e (commits b6ddaf19 and f1a5c42a on d6f47cb4),
recorded in TREE.txt in this folder. This is the tree to push.

## Non-blocking

G, N, O. The three answers agree: the two commits fix the two reproduced hangs and nothing else;
`backup_do()` owns the chain of tasks; the new put task is linked to the sender with the helper the
function already uses twice (`_cancel_on_error()`, d4e91209), so it is not a second mechanism;
nothing is to delete; the two-line check of round 3 is not the better form (unit arm G fails, and
L2 hangs on the stock package in that order). No change.

O1. Drop the paragraph "run_backup() in the tests now limits a backup to 10 seconds, so a hang
fails the test." from the first commit's message: kept. The commit changes `run_backup()`, an
existing helper that every test of the class uses, and C4.3 asks the description to say so when an
existing test changes. N asked in round 3 for that sentence as its own paragraph. The guide's body
lengths are reference data, not a limit.

O2. The edited class docstring: kept. It describes the class now that it also tests a target qube
(round 3, G10).

O3. The docstring of `_cancel_on_error()` names the chain producer, sender, target and not the new
link: no change, as O says. Editing it would change a maintainer's docstring beyond the bug.

O4. Round 3, G1 and G2: O, G and N confirm both are resolved on this tree.

N. N reports no warning and no leaked task with Python's dev mode and PYTHONASYNCIODEBUG=1. Nothing
to answer.

`git diff --shortstat d6f47cb4`: before this round `2 files changed, 96 insertions(+), 7
deletions(-)`, after it the same.

Checker on this tree (style_check.py 520918e5, 15 Dec): `--kind shape` 0 failures, 1 warning
(`old-tests`: the class docstring and the unbounded `run_until_complete` in `run_backup()`, round 3
G10); `--kind commit-msg` 0 failures on both messages, 1 warning each (`prefix`: `backup:`, which
the file's own history uses, Marek's 5e6ba4ff, ec10371a and 8a04abe4).
