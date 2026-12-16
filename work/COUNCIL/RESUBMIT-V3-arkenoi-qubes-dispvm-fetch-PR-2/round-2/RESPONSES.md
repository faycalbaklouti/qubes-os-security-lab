# Round 2 (patch) responses: author Claude Opus 5.5

Critic: openai/gpt-6.3-astra (one valid critique, 2 blocking, 8 non-blocking points).
`git diff --shortstat origin/main` before this round: `4 files changed, 23 insertions(+), 7 deletions(-)`; after: the same (only README wording and commit messages changed; `qubes-dispvm-fetch` blob `5195e9e` unchanged).

## Blocking

B1 The revert arm was incomplete: accepted, fixed. The context log was copied while arm C still ran. All arms were run again to completion on the revised commits (`suite-arms.log` in round 3): A, the test commit on the base; B, the final branch; C, the final branch with the fix reverted; D, the fix commit alone. Each arm prints its commit and tree and ends with its totals line.

B2 "Any other entry rejects the whole transfer" is stronger than the code: accepted, fixed in the README and the commit message. A link that has the requested name is skipped, as links always are, and the archive root is ignored, so the rule is about names. README: "in `--file` mode, rejects the whole transfer if an entry has a name other than the requested file". Commit message: "reject the whole transfer if an entry has another name". The archive root has no name (`check_member_name()` returns `[]` for it and `receive()` skips it), so it needs no separate qualifier.

## Non-blocking

N1 Check placement: kept as is.
N2 `only=None`, sanitized name in file mode only: kept as is.
N3 Three cases in the existing harness: kept as is.
N4 Harness exit-code convention: kept; the live proof records the full tool output, the verification line on the base and the empty output directory after rejection (`e2e-run.log`).
N5 Commit 1 lead overlooked filtering and staging: accepted. Now: "A compromised disposable can add files to the output directory during a --file download. With --sha256, dom0 hashes only the requested file and still prints "SHA-256 verified in dom0"."
N6 Commit 2 passive clauses: accepted. Now: "With --sha256, the tool must accept the requested file alone and reject it when an extra file follows. With plain --file, it must reject a single file under another name."
N7 README "Tests" list: accepted. The parenthesis ends after the HTML case, then "Three cases check `--file` downloads: the requested file alone, an extra file and a file under another name."
N8 Commits, subjects, `Fixes #1` last, no version change, no logs: kept as is. The S11 warnings are the literal options `--file` and `--sha256`.
