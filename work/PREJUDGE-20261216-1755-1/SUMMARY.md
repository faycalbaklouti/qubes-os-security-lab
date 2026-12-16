# PREJUDGE-20261216-1755-1: summary

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (with the qubes-app-linux-split-ssh guide) 2026-12-16T17:56Z. Judge model: Claude Opus 5.5 (anthropic/claude-opus-5-5), no fallback.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-app-linux-split-ssh-PR-3 (QubesOS/qubes-app-linux-split-ssh#3, pr-revision with reply) | post | Does what DemiMarie asked: an existing but unreadable option file is now an error. A 2-line fix commit is followed by a separate tests commit. The code council ended with a clean shape round on tree e519a7d4, granted by the orchestrator, and the prose and reply rounds are clean. Title [sec:mid] matches the SEC-KIND-XFAM confirmation and issue #11396. | pr-body 0 FAIL 1 WARN; reply 0/0; commit 1 0/0; commit 2 0 FAIL 1 WARN; shape 0 FAIL 1 WARN |

Verdict: `JUDGE-QUEUE/verdicts/RESUBMIT-V3-app-linux-split-ssh-PR-3.json` (tree e519a7d4912ea96868ddf7c09f0b683fe887975f, body sha256 f4cfb6f5..., reply sha256 a3c9ed7d..., PR head seen b17a6d9, last other activity 2026-12-14T17:23:45Z). The style-check outputs are in `style/`.

## Answers to the WARNs

- pr-body S6 long sentence: it's the disclosure, which the rules require as one sentence.
- commit 2 prefix `tests:`: the repository guide (section 5) allows a `component:` prefix such as `tests:`, and this commit holds only tests.
- shape old-tests: the 4 removed test lines are the poll loop of `wait_for_socket()`, moved into `wait_for()`. No assertion was removed.

## Notes for the orchestrator

- The pending retitle item `JUDGE-QUEUE/items/SEC-KIND-XFAM-QubesOS-qubes-app-linux-split-ssh-3.json` is superseded by this item. Its anchor sentence isn't in the new body, so please retire it once this item is applied.
- push.md names the proof permalink at 3a7279bd, but the body and the item use 5b492b05. I checked the body's link (5b492b05) and it serves the proof README. push.md isn't posted.
- lanes4 doesn't resolve from aws2. No submitted file comes from a lanes4 lane: the code lane rewrote every line, and its transcripts on aws2 cover all of it.

## Models used, per step (this lane)

| Step | Model |
|---|---|
| judging (all checks, verdict, this summary) | Claude Opus 5.5 |
