# DECISION: arkenoi/qubes-dispvm-fetch#2

Decision: rewrite. The behaviour stays; the code, the tests, the commits and the text are new.

## State read (16 Dec, 03:40-04:20 UTC)

- PR #2, open, head `76afb7860b98b67553ed4c795ea07cd170785c23` on `faycalbaklouti/qubes-dispvm-fetch` branch `fix/single-file-tar-extraction` (`git ls-remote`), base `main` = `1cb87db8c9d99a9aa984a6075c7d78198fe61e3a`, unchanged since the PR was opened. One commit, subject `[low priority] Restrict --file/--sha256 receive() to requested member`, 6 insertions and 2 deletions in `qubes-dispvm-fetch`, no test, no README change.
- No review, no comment, no label on the PR or on issue #1 (GitHub snapshot of 16 Dec 03:03 UTC, and the issue list read anonymously at 03:46 UTC). Nobody asked for a change, so no reply is owed.
- Our records: issue #1 and PR #2 in the tracker's docs/submissions.md, both `sec:low`; title retag and grounds paragraph applied on 14 Dec (JUDGE-QUEUE/done/SEC-KIND-XFAM-arkenoi-qubes-dispvm-fetch-2.md); the issue rework `RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1` is queued and quotes the rejection message `unexpected archive entry in --file mode: planted-extra.txt`. No other PR or issue covers this. Not a duplicate.

## Why rewrite

1. The code was written by Gemini 4 Neon (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB: the commit appeared in session ses_da7909c37ffe5Dsrj3QQ4YhLsW right after it ran `git commit`; model ids gemini/gemini-4-neon). Code a Gemini model wrote is written again in this lane by a Claude model.
2. The PR has no test in the repository's own suite (the 39 bypass checks of the issue ran in our harness, outside the repository).
3. The commit subject carries the old `[low priority]` prefix and names a function; the body predates the 15 Dec rules.

## What changed and why

Owner: `receive()`, the only function that decides entry by entry what dom0 accepts from the disposable's stream. The fix stays there.

| | old head `76afb78` | new branch |
|---|---|---|
| check | `single_file is not None and (parts != [single_file] or not m.isreg())` | `only is not None and parts != [only]` |
| place | after the entry limit, before `.git` and links | same |
| message | `unexpected archive entry in --file mode: <entry>` | same (the queued issue text quotes it) |
| README | none | one bullet in "How it works"; "Tests" lists the new cases, 28 |
| tests | none in the repository | 3 cases in `tests/evil.py` and `tests/hostile.sh`, own commit |
| commits | 1 | 2: fix, then tests |

The type check of the old head is dropped: with the name check alone, nothing but the requested file can reach the output directory. A link or a `.git` entry under another name fails the name check. A link under the requested name is skipped as links always are, and the transfer then ends as "nothing was received"; a directory under that name ends the same way or as a path clash. So `not m.isreg()` added a branch without changing what can be written.

`git diff --shortstat origin/main`: old head `1 file changed, 6 insertions(+), 2 deletions(-)`; fix commit `2 files changed, 9 insertions(+), 3 deletions(-)` (code 7+3, README 2); whole branch `4 files changed, 23 insertions(+), 7 deletions(-)`. The growth is the README bullet and the tests, which the 15 Dec standard asks for; the code change is one line longer than the old head because of the docstring line.

Duplication count (C3.7): the expression `parts != [` occurs 0 times on the base and once on the branch; no other place in the file filters entries by name.

## Final branch

- `9637d26d125e7b94802a2fdf4b66245ed68e3ebd` Accept only the requested file in --file mode (code and the README rule)
- `c870e24454455651495e4b41437e54af2a7157a9` Test --file downloads with an extra or renamed file (three cases, README "Tests")
- tree `d2ac77f30d51b2c9611f2bc7cc6e4fbf95863fed`, judged `ship` by the shape round (COUNCIL/RESUBMIT-V3-arkenoi-qubes-dispvm-fetch-PR-2-shape/round-1)
- Council round 2 changed only wording: the README rule and the fix commit message now say "if an entry has a name other than the requested file", since a link under the requested name is skipped, not rejected. The script stayed byte-identical (blob `5195e9e`), so the end-to-end run of the earlier commit covers it.

## Proof

- Suite, three arms (aws2, as an unprivileged user; root is refused by the tool): the test commit on the base 26/28 (`download-extra` and `download-renamed` fail), the final branch 28/28, the final branch with the fix reverted 26/28 (same two). The fix commit alone 25/25.
- End to end on bare-metal Qubes OS 4.3.2 (perf3bm, KSM off), real disposables, run as the dom0 user: stock and reverted wrote `planted-extra.txt` next to `artifact.txt` after "SHA-256 verified in dom0" (exit 0); the final branch rejected the transfer and the output directory stayed empty (exit 1). Normal use on the final branch: a clean `--sha256` download, a `--git` clone and an auto-detected clone all worked, and no disposable was left behind.
- The old proof (12 Dec, head 76afb78) is not reused: the shipped file changed.
- Scratch check, not in the PR: a plain `--file` download without `--sha256` through the repository's harness on the final script. The requested file alone is accepted (exit 0, one file), and with an extra file the transfer is rejected (exit 1, "unexpected archive entry in --file mode: planted.txt").

## Models (this lane)

Decision, code, tests, commit messages, e2e recipe and runs: Claude Opus 5.5 (writer gate; Fable 5.2 was unavailable at lane start). No reused code from another lane.
