# Round 2 (shape, tree bf2de57): answers, RESUBMIT-CODE-unman-shaker-36

Author: Claude Opus 5.5. The round reviewed tree `bf2de5749eca4d585f9f6fac39f383ead6e1a239`
(`git rev-parse 45a08709459b30a9d7b90869b3eef21c7cba59ee^{tree}`, recorded in TREE.txt). RESULT clean: 0 blocking
points, verdict `ship` from all three critics.

The two critiques from families other than the author's are GPT 6.3 Astra (OpenAI) and Gemini 4 Neon (Google). The
slot configured for Claude Fable 5.2 ran on Claude Fable 5.1 and Claude Opus 5.5 (`actual:` in SUMMARY.md). That is
the author's own family, so it counts as an extra read only; its points are answered all the same.

Shortstat against `main` before and after this round: `1 file changed, 3 insertions(+)` both times (no code change).

## GPT 6.3 Astra (ship, 5 non-blocking notes)

N1. The diff only rejects a name that differs from the authorized argument, before the path is built: agreed, no
change.
N2. `git/qubes.Git` line 12 is the only new comparison, before `path=` on line 13: agreed, it stays there.
N3. No existing helper, constant or fixture does the comparison; lines 8-9 set the refusal idiom: agreed. This
matches the owner note and the one-place count in NOTES.md.
N4. Nothing to remove; the comment explains why the argument matters: agreed, the comment stays.
N5. Calls with a missing or empty argument now fail, also under a wildcard rule: agreed. This is FACTS.md fact 12, a
visible clause in the PR text; the live run shows the plain `qubes.Git` call refused (`anyrepo2-pr.log`) and
`dash-unit.txt` covers the empty argument.

## Gemini 4 Neon (ship, no notes)

Nothing to answer. Its five answers agree with DECISION.md: one comparison at line 12 in the file that owns the
mapping, no second place doing the same job, the `|| exit 1` idiom reused, nothing to delete, and one intended
behaviour change (calls without an argument are refused), which the shipped `git-qrexec` never makes.

## Slot configured for Claude Fable 5.2 (ran on Claude Fable 5.1 and Claude Opus 5.5; ship, 3 non-blocking notes)

N1. The comment could be one line (`# dom0 policy allowed only the repository named in the qrexec call`): rejected
for now, with the critic's own reason. It is wording only, and a force-push for wording costs the maintainer a new
review and breaks the proof's file hash. If the branch is ever pushed for another reason, the one-line comment goes
in then.
N2. "normal use does not change" in the commit message is true for the shipped client, but calls without an argument
are now refused: accepted as the critic proposes. The PR text says it (FACTS.md fact 12); the commit is not amended.
N3. Keep the `git:` subject prefix: agreed. unman merged tlaurion's PR #21 with its own subject (merge 49ae740), and
no maintainer comment asks for the `Sys-git - ...` form.

## Result

Keep commit 45a0870 and tree bf2de57; no push. The queue item records this tree hash; any later edit to the branch
needs a new shape round.
