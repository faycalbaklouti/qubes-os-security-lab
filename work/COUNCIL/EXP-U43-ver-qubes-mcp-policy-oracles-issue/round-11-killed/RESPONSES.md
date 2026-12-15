# Responses to council round 11 (cut off): EXP-U43-ver-qubes-mcp-policy-oracles-issue

Answered by Claude Opus 5.5 on 15 Dec 2026. Round 11 started at 09:45 UTC. The lane session that ran it ended at 10:08 UTC, and council.py stopped with it, before ai-gateway/gemini/gemini-4-carbon finished as the stand-in for openai/gpt-6.3-astra, whose answer was a 1-byte file. No SUMMARY.md was written, so the round has no result. Two critiques had finished: ai-gateway/gemini/gemini-4-neon (ready, 0 blocking points) and anthropic/claude-opus-5-5 (ready after the non-blocking changes, 0 blocking points). The partial round is kept as `round-11-killed/`, its text as `issue-round-11-killed.md`. Round 11 runs again on the revised text, with `--author anthropic/claude-opus-5-5` because the edits below are Opus 5.5's.

## ai-gateway/gemini/gemini-4-neon

1. W7, "its clock-sync request" in the paragraph on the costs of each service. Declined: "its" can only refer to AI space, the one noun in the sentence that makes a request, and the next paragraph repeats the noun.
2. Scope of "From a lead or a worker without the `anon-vm` tag". Declined: the sentence is true as written. A wider subject would claim the same for every other kind of caller in AI space, and the text would then need to name each exception the rules make, as the round-7 critics asked for such claims.
3. Proof page, "Every call from the hub, the lead and the qube tagged `anon-vm` returned 0 for every qube tried." Fixed: the sentence was wrong for the date call of the qube tagged `anon-vm`, which the same trace records as `CONTROL whonix GetDate -> @default: rc=126`. It now has the wording of the issue: "Every call in this run returned 0, except the expected refusal of the date call from the qube tagged `anon-vm`." The later clause on that refusal is gone, since this sentence carries it.
4. The KSM line of the proof index and the checker. Already fixed when this answer was written: the index says "KSM was off (`ksm_run=0`), and no claim on these pages depends on memory or timing.", and the checker passes it (`--kind issue`, 0 failures, exit 0). The round-11 input still had the old line.

## anthropic/claude-opus-5-5

1. W1/T1, naming both services in the fourth sentence of paragraph 1. Declined: with the two names the subject grows to ten words, which the checker flags as a heavy subject (S2), and the code block and the table name both services two paragraphs later.
2. W9, "the hub call" in the second fold. Fixed with your wording, in the fold and in the matching sentence of the proof page: "the hub's date calls". The first-prototype trace shows the five date calls of the hub with the exit codes of 1.2.0 (`traces/name-probes.after-first-prototype.txt`, lines 11-16).
3. The cited lines, counts and test reasons. No change.
4. The S6 warning on the `Models used:` line. No change.

Choice (two options and one question per service, no recommendation): kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page `name-probes.md`: 0 failures. Proof index: 0 failures.
