# PREJUDGE-20261215-1058-1

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (clear-human-communication rules from AGENTS.md) 2026-12-15T10:59Z; guide read: qubes-doc 2026-12-15T11:00Z.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-CODE-doc-1788 (QubesOS/qubes-doc#1788, pr-revision) | post | One commit by Fable 5.2: tree 3f3e1257 = tree_hash = council shape round TREE, on base 43dfee9c, which is still upstream main. The body (sha256 a9f6393d) is byte for byte the input of the clean prose round 4. The PR has no comments or reviews from anyone (live read 11:41 UTC, head 5a2771e9). | pr-body: 0 FAIL, 1 WARN; commit-msg: 0 FAIL, 0 WARN; shape: 0 FAIL, 0 WARN, tree 3f3e1257 |

Verdict: `JUDGE-QUEUE/verdicts/RESUBMIT-CODE-doc-1788.json`. Style-check outputs: `style-check/sc-body.txt`, `sc-commit.txt`, `sc-shape.txt` in this folder.

## WARN answered

- S6 long_sentence on the `Models used:` line: that line has the prescribed one-line form, so it stays.

## Notes for the executor

- New title: `Emergency restore v4: extract only verified parts [sec:low]`, which is the commit subject plus the unchanged tag.
- No review by another person exists, so `--last-review` was not passed to the shape check, and `last_other_activity_seen` is null.
- Proof permalink tracker f54a159d is already on the tracker's origin/main. It carries every number in the visible text (53 of 56, none of 56, 40 runs with exit 2, 100 MiB, Debian 13, GNU tar).
- There is no reply_file, so no reply_sha256.

## Models

| Step | Model | Source |
|---|---|---|
| This judgement | Claude Opus 5.5 (anthropic/claude-opus-5-5; one retry ran on the ai-gateway-anthropic route of the same model) | this session |
| Patch and commit message | Claude Fable 5.2 | aws2 /srv/lanes/RESUBMIT-CODE-doc/out.jsonl: 837 of 837 assistant messages anthropic/claude-fable-5-2 |
| Body text | Claude Fable 5.2 (attempt-1: 501 messages, plus 30 Opus 5.5) and Claude Opus 5.5 (session 2: 249 messages) | /srv/lanes/RESUBMIT-PROSE-doc transcripts; no Gemini message |
| Finding, verification | Claude Opus 5.5, Claude Fable 5.2 | RESUBMIT-ATTRIB/attribution.json |
| Critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 | council SUMMARY.md files |

Nothing was pushed, posted or mailed. No item, body, bundle or claim directory was touched. One scratch directory created under this lane dir on aws was removed; local scratch is under /srv/lanes/PREJUDGE-20261215-1058-1/w.
