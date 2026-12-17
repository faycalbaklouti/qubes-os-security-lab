# PREJUDGE-20261217-1948-1

skills loaded: qubes-code-quality qubes-description-quality clear-human-communication qubes-submission-council (guide read: qubes-core-admin), before the first repository read.

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-1029-ben2-pr1029 (QubesOS/qubes-core-admin#1029, pr-revision) | post | Does what ben-grande asked on 17 Dec (regression tests for the netvm switch of a running HVM, unplug at boot in the commit message). It is one tests commit on current main, tree a5de6b3f equals the shape-reviewed tree, code and text by Claude Opus 5.5 reviewed by GPT 6.3 Astra, and the body is the clean prose round 2 text plus the proof link fill. | pr-body: 0 FAIL, 1 WARN; commit-msg: 0/0; shape: 0/0 |

WARN answered: S6 long_sentence on the disclosure line. The rules require the disclosure to be one sentence, so it stays as written.

Notes for the executor and the orchestrator:
- The approved body sha256 is fb8b5c59 (file at 19:48:24Z). The item's `planned_sha256` (df5340a6) is the text before the PROOF_URL fill, and the recorded post-fill hash (ba9c10aa) is stale. I checked by diff that the only change from the round-2 cut text is the permalink at tracker commit 9d61353d.
- Patch council round 1 has no RESPONSES.md in its folder. Its answers to the two blocking points are in the round-2 context, which the round-2 critic received (`inputs/council-context-patch-1029-r2.md`), and round 2 is clean. I counted that as answered.
- RESUBMIT-ATTRIB/attribution.json doesn't exist. attribution-v1.json covers only the replaced refusal commits, and this head is new code written entirely in the Opus 5.5 session.
- The net.py reply (RESUBMIT-V3-core-admin-1029-ben2-reply-622) is ordered after this item. The body's "asked about in the review thread" depends on it being posted.

Verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-1029-ben2-pr1029.json

## Models used
| step | model |
|---|---|
| judging, all checks, this summary | anthropic/claude-opus-5-5 (every assistant message of this session; no refusal fallback) |

## Style-check output
```
INFO title: 36 characters before the tag
INFO words: 270 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
INFO S2 heavy_subject: [low] line 1: "A running HVM that uses its emulated network card" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 3: "Untrusted software in an HVM that uses its emulated network card (n..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 7: "A Windows qube with the Qubes Windows Tools network driver" -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 long_sentence: [high] line 70: "Written with AI assistance: Claude Opus 5.5 wrote the tests and thi..." -> split after the main clause; one proposition per sentence
result: 0 failures, 1 warnings
rc=0

INFO subject: 36 characters; QubesOS/qubes-core-admin subjects: median 44, p90 61
result: 0 failures, 0 warnings
rc=0

INFO tree: a5de6b3fc8415a926755a2fcdab008b6c6e1ddcc (record this hash with the shape review; push only this tree)
INFO size: 0 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 27 test code lines for 0 non-test lines
INFO review-gap: 10.8 h after the last review by another person (no fixed wait, C6.2)
result: 0 failures, 0 warnings
rc=0
```
