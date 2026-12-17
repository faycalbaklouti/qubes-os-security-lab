# SUMMARY: POSTJUDGE-20261217-0316-1

Judge: Claude Opus 5.5 (this session's transcript: 28 of 28 assistant messages anthropic/claude-opus-5-5 at the time of writing). Final live reads 2026-12-17T03:23Z (anonymous API), verdicts written 2026-12-17T03:27:35Z.
skills loaded: qubes-description-quality, qubes-submission-council (and the rules in context: AGENTS.md files, JUDGE-QUEUE README step 3) 2026-12-17T03:18Z.

| item | decision | reason | style-check |
|---|---|---|---|
| DISCLOSURE-REVIEW-20261217-p1-core-admin-1000-r4951519200 | post | Only the disclosure line changes, adding GPT 6.3 Astra's shape review (ship) of tree 4a031e18, which is still the live head tree. The live body still matches old_body_sha256 and nobody replied or quoted. It is a review comment: the executor must use /pulls/comments/4951519200 (the /issues/comments/ endpoint returns 404, so an executor without that path fails safe). | reply: 0 FAIL, 2 WARN W11 in unchanged posted sentences |
| DISCLOSURE-REVIEW-20261217-p2-desktop-linux-manager-366-c7787897552 | post | Only the disclosure line changes, adding GPT 6.3 Astra's review of the two commits (patch round 2 clean, shape round 3 ship on tree 69378b22 = live head tree). | comment: 0 FAIL, 1 WARN S6 on the one-sentence disclosure, which must stay one sentence |
| DISCLOSURE-REVIEW-20261217-p3-app-linux-split-ssh-3-c7780729994 | post | Only the disclosure line changes, adding GPT 6.3 Astra's review (patch rounds, shape ship on tree e519a7d4 = live head tree). | comment: 0 FAIL, 0 WARN |
| DISCLOSURE-REVIEW-20261217-p4-builder-gentoo-15-c7765178269 | hold | Gemini 4 Neon also reviewed this change (shape round 1, shrink), and the new sentence names only GPT 6.3 Astra. The PR head also moved to 18fb208 (tree 0178146) at 02:28Z, after the item was written, and DemiMarie answered the comment at 00:15Z. Fix: lane DISCLOSURE-REVIEW-20261217 re-checks the comment against the current thread, names both reviewers, runs a cut-only round and re-queues, after the maintainer-priority reply to DemiMarie. | comment: 0 FAIL, 1 WARN W11 in an unchanged sentence |
| EXP-U52-ver-qubes-air-sshproxy-bypass | post | All four security grounds are in the first paragraph and match the proof page at tracker 0140b61. sec:low agrees with EXP-U52-XFAM. No duplicate, qubes-air head still 0fc61e9, and the dependency #98 is posted. The body is the round-13 artifact plus three mechanical fills (title move, TRACKER_SHA, the #98 link). The item's own body_sha256 field (44de15b2) predates the #98 fill. The verdict carries the file's real hash 3e0154e0. | issue: 0 FAIL, 2 WARN (the `Security:` title prefix is the repository's convention, its outside reports #2-#5 use it; S6 on the one-line Models used trailer) |

No mail items in this batch.

## Steps and models (from the transcripts)

| item | step | model |
|---|---|---|
| p1-p4 | new disclosure sentences, records, plan | Claude Opus 5.5 (DISCLOSURE-REVIEW-20261217: 111/111 assistant messages) |
| p1-p4 | cut-only rounds, plan critique | GPT 6.3 Astra (actual gpt-6.3-astra) |
| p1 | code of the revision; shape review | Claude Opus 5.5; GPT 6.3 Astra |
| p2 | commits; patch and shape review | Claude Fable 5.1; GPT 6.3 Astra |
| p3 | code; patch and shape review | Claude Opus 5.5; GPT 6.3 Astra |
| p4 | code; reviews | Claude Opus 5.5; GPT 6.3 Astra (patch r2, shape r2) and Gemini 4 Neon (shape r1), the omission behind the hold |
| EXP-U52 | finding | Gemini 4 Neon (EXP-U52: 96/96) |
| EXP-U52 | verification and live runs | Gemini 4 Neon 37, Claude Fable 5.2 28 (EXP-U52-ver) |
| EXP-U52 | kind and priority review | Claude Opus 5.5 (EXP-U52-XFAM: 59/59) |
| EXP-U52 | text, proof pages, parser checks | Claude Fable 5.2 and Claude Opus 5.5 (COMMUNITY-SEC-DRAFT attempts 1-9 and final, Claude only) |
| EXP-U52 | council critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5, Claude Fable 5.2 (round 10's Fable 5.1 critic failed, no valid critique) |
| all | judging | Claude Opus 5.5 (this lane) |

## Notes for the orchestrator

- The items had `last_other_activity_seen` empty for p1-p3. The verdicts record the real values from the final read: p1 2026-12-16T14:05:06Z, p2 2026-12-16T19:59:25Z, p3 2026-12-14T17:23:45Z, all before our comments.
- builder-gentoo#15: DemiMarie's 00:15Z comment needs a maintainer-priority answer, and the head moved at 02:28Z. Check whether a lane already answered.
- post_apply.py: the 14 Dec copy on aws2 (/srv/lanes/OPS-POST-APPLY/out/post_apply.py) has no comment-edit path at all. The workstation copy must edit p1 through /pulls/comments/.
- Nothing was posted, pushed, mailed or written to claimed/, held/ or done/. No council round was run. No subagent was started.

## style-check output (exact bytes approved or held)

### p1

```
INFO words: 103 visible words; replies maintainers approved: median 13 words (information, never a gate)
WARN W11 identifier_density: [high] line 1: "I left the check out of `Firewall.save()` because it would skip the..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 1: "In a scratch run, the check in `save()` left the expired rule in `f..." -> name the behaviour in words; keep one identifier
result: 0 failures, 2 warnings
rc=0
```

### p2

```
INFO words: 129 visible words; replies maintainers approved: median 13 words (information, never a gate)
WARN S6 long_sentence: [high] line 3: "Written with AI assistance (Claude Fable 5.1 wrote the two commits ..." -> split after the main clause; one proposition per sentence
result: 0 failures, 1 warnings
rc=0
```

### p3

```
INFO words: 168 visible words; replies maintainers approved: median 13 words (information, never a gate)
INFO S3 agentless_passive: [low] line 1: "is fixed" -> name the actor as subject: `qubesd removes the rule`
INFO W3 light_verb: [low] line 3: "make either change" -> use the verb the noun names (change)
result: 0 failures, 0 warnings
rc=0
```

### p4

```
INFO words: 89 visible words; replies maintainers approved: median 13 words (information, never a gate)
WARN W11 identifier_density: [high] line 1: "I left `sqv` out because it needs current Gentoo keys in `keys/` an..." -> name the behaviour in words; keep one identifier
result: 0 failures, 1 warnings
rc=0
```

### u52

```
WARN title: issue titles carry no component prefix; maintainers set the C: label
INFO title: 87 characters before the tag
INFO words: 692 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 1: "`唯一可信授权决策点 = 本地 dom0`](https://github.com/slchris/qubes-air/blob/0f..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN S6 long_sentence: [high] line 140: "Models used: finding by Gemini 4 Neon, verification by Gemini 4 Neo..." -> split after the main clause; one proposition per sentence
result: 0 failures, 2 warnings
rc=0
```
