# SUMMARY: PREJUDGE-20261216-1906-1

Judge model: Claude Opus 5.5 (every assistant message in this session's transcript is claude-opus-5-5). Lane host aws2 (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Checked at 2026-12-16T19:15:15Z.

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont | post | Restores ben-grande's fbe494a unchanged with two fixes and the tests in their own commit, as he agreed on #65. Tree 30078581, body and title are byte for byte the clean shape round 2 and prose round 2 artifacts (PROOF_URL filled in), and the code and text were written by Claude (Opus 5.5 code, Fable 5.1 draft). | pr-body 0 FAIL / 1 WARN; commit-msg x4 0 FAIL / 0 WARN; shape 0 FAIL / 1 WARN |

## WARNs
- pr-body and shape, `lead: the first sentence names code`: the first word is `qvm-usb detach`, the command whose failure is the symptom. That's the clearest lead for this maintainer, and plan round 3 answered it the same way.

## What I verified myself
- Bundle `cache-restore.bundle` (sha256 ec43f62c...) verifies on upstream main 9d4e53d. Head 59d32b42 has tree 30078581 = item tree_hash = shape round 2 TREE. The branch diff equals final.diff from shape round 2.
- Commit 76f979f has the same patch-id as ben's fbe494a and keeps his authorship. The three new commits are authored and committed as faycalbaklouti noreply, with no trailers. Fixes touch only core3ext.py and the tests sit alone in the last commit.
- My own TC_30 re-run: 9d4e53d, 76f979f, d6a5723 and 55f67c5 each give 15 OK; 59d32b4 gives 18 OK; the new tests on 4591e95 give FAILED (failures=2, errors=1).
- Transcripts on aws2 (this host): code lane attempt-1, attempt-2 and out.jsonl are all claude-opus-5-5. The body draft has WRITER-OUT model=claude-fable-5-1. There is no Gemini span. lanes4 doesn't resolve, but no part of this item came from a lanes4 lane.
- Final anonymous read at 2026-12-16T19:15:15Z: PR #65 is open, head a6c13960, main 9d4e53d. The last activity by someone else is ben-grande at 2026-12-16T17:24:48Z.

## Notes for the orchestrator (not blocking)
- The published proof page doesn't say KSM was off (FACTS.md does), and it doesn't map the body's role names sys-usb and work to the logged qubes e2e-v3usb-back and e2e-v3usb-front. A later proof-page refresh could add one sentence for each.
- The proof table says none of a6c13960's lines ship. The new backend commit has three lines that match the old Gemini head textually (the obvious fix), but the transcript shows Opus wrote them with its own edits, so the authorship claim stands.

## Models used
| step | model |
|---|---|
| all checks, re-runs and this verdict | Claude Opus 5.5 |

## Style-check outputs

### pr-body
```
INFO title: 44 characters before the tag
WARN lead: the first sentence names code: '`qvm-usb detach` failed because the cached attachment list named the f'
INFO words: 131 visible words; QubesOS/qubes-app-linux-usb-proxy non-empty merged PRs: median 20, p75 34, p90 75; reference 70 typical, 110 long (information, never a gate)
result: 0 failures, 1 warnings
exit=0
```

### commit-76f979f
```
INFO subject: 28 characters; QubesOS/qubes-app-linux-usb-proxy subjects: median 37, p90 60
result: 0 failures, 0 warnings
exit=0
```

### commit-d6a5723
```
INFO subject: 52 characters; QubesOS/qubes-app-linux-usb-proxy subjects: median 37, p90 60
result: 0 failures, 0 warnings
exit=0
```

### commit-55f67c5
```
INFO subject: 56 characters; QubesOS/qubes-app-linux-usb-proxy subjects: median 37, p90 60
INFO S2 heavy_subject: [low] line 5: "A failed attach, for example to a qube without qubes-usb-proxy" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 8: "be detached" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 0 warnings
exit=0
```

### commit-59d32b4
```
INFO subject: 54 characters; QubesOS/qubes-app-linux-usb-proxy subjects: median 37, p90 60
result: 0 failures, 0 warnings
exit=0
```

### shape
```
INFO tree: 30078581ca317da59eab9275ae63d926fcf9a918 (record this hash with the shape review; push only this tree)
INFO size: 30 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 41 test code lines for 12 non-test lines
INFO review-gap: 1.8 h after the last review by another person (no fixed wait, C6.2)
WARN lead: the first sentence names code: '`qvm-usb detach` failed because the cached attachment list named the f'
INFO words: 131 visible words; QubesOS/qubes-app-linux-usb-proxy non-empty merged PRs: median 20, p75 34, p90 75; reference 70 typical, 110 long (information, never a gate)
result: 0 failures, 1 warnings
exit=0
```
