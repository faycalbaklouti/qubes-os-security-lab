# PREJUDGE-20261217-1523-1: summary

Judge: Claude Opus 5.5 (`claude-opus-5-5`; all 110 assistant messages of this session's out.jsonl, no refusal fallback). skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (rules from context) 2026-12-17T15:24Z.

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-core-admin-client-PR-541-r4 (QubesOS/qubes-core-admin-client#541) | post | The rebase onto main 5045a7b keeps the 16 Dec design (one `elif` in #445's loop, tests in their own commits) and still fixes a gap main has: test_020 fails on main and with the fix reverted. The shape review passed tree 63b99eb1, the body is the clean round-3 cut text with only the proof link filled in, and nobody has asked for anything since the 16 Dec push. | pr-body 0 FAIL, 3 WARN; commit-msg 0/0 on all three; shape 0/0 |

Verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-client-PR-541-r4.json (tree 63b99eb1cc0b9277092e34c03a778c45aaed54f1, body sha256 a997b79307e9a9ee4a3ef13d5d58ac029b204b138dc7b9ab2620122df453fc67, PR head seen 3e3dbeb09abb9c84e2a06531c6de996493679187, last other activity 2026-12-15T03:05:18Z).

## WARN answers

- S6 long_sentence on the final line: it is the disclosure sentence, which must stay one sentence at the end of the body, and it is the live PR's sentence word for word.
- S6 dash_semicolon (two): the semicolons split the models clause inside that one disclosure sentence. Ending the sentence there would break the one-sentence disclosure rule.

## What I checked by hand

- Ran TC_00_VMCollection on a fresh clone: it passes on main 5045a7b and on each of 711a7df, 456f758 and 6ae22af, and test_020 fails once 456f758 is reverted.
- The shape round 2 mbox matches the bundle's commits; the bundle head's tree matches tree_hash; upstream main is still 5045a7b.
- The body's code claims hold on main: `_invalidate_cache_all()` clears `_power_state_cache`, and `get_power_state()` ignores the cache when caching is off.
- Every number and decisive line in the body is on the 5126b2c proof page or in its logs.

## Notes for the orchestrator

- R/RESUBMIT-ATTRIB/attribution.json is missing on the lab host (only attribution-v1.json is there). The copy under aws2 /srv/lanes/PREJUDGE-20261216-0441-1/scratch/attribution.json has the DEEP-ATTRIB entry naming Claude Opus 5.5 for the original 873d64a, which matches the proof page.
- `ssh lanes4` does not resolve. No item step depended on lanes4: every transcript involved is on aws2.
- The disclosure names GPT 6.3 Astra as a reviewer only, though its cut-only rounds reworded the body. The proof page states the cuts, and this is the standard 15 Dec pipeline, so I didn't count it against the item.

# style-check output

## pr-body

    INFO title: 48 characters before the tag
    INFO words: 158 visible words; QubesOS/qubes-core-admin-client non-empty merged PRs: median 23, p75 45, p90 88; reference 80 typical, 130 long (information, never a gate)
    WARN S6 long_sentence: [high] line 32: "Written with AI assistance: AI agents found the problem, wrote the ..." -> split after the main clause; one proposition per sentence
    WARN S6 dash_semicolon: [high] line 32: ";" -> end the sentence at the semicolon
    WARN S6 dash_semicolon: [high] line 32: ";" -> end the sentence at the semicolon
    result: 0 failures, 3 warnings
    exit=0

## shape

    INFO tree: 63b99eb1cc0b9277092e34c03a778c45aaed54f1 (record this hash with the shape review; push only this tree)
    INFO size: 4 changed non-test code lines (above 30 needs a written reason, C3.1)
    INFO test-ratio: 22 test code lines for 2 non-test lines
    INFO review-gap: 60.4 h after the last review by another person (no fixed wait, C6.2)
    result: 0 failures, 0 warnings
    exit=0

## commit-711a7df

    INFO subject: 58 characters; QubesOS/qubes-core-admin-client subjects: median 42, p90 61
    result: 0 failures, 0 warnings
    exit=0

## commit-456f758

    INFO subject: 48 characters; QubesOS/qubes-core-admin-client subjects: median 42, p90 61
    INFO S3 agentless_passive: [low] line 11: "is cached" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 0 warnings
    exit=0

## commit-6ae22af

    INFO subject: 60 characters; QubesOS/qubes-core-admin-client subjects: median 42, p90 61
    result: 0 failures, 0 warnings
    exit=0
