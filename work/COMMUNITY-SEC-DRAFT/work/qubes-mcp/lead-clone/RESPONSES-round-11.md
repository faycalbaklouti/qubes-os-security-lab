# Responses to council round 11: EXP-U43-ver-qubes-mcp-lead-clone-issue

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (2 valid critiques, 0 blocking points). openai/gpt-6.3-astra: ready after the non-blocking changes; ai-gateway/gemini/gemini-4-neon: ready. ai-gateway/gemini/gemini-4-carbon timed out after 900 s.

This round confirms the text of round 10, which is unchanged byte for byte. Round 10 was clean, but its two valid critiques were from GPT 6.3 Astra and Claude Fable 5.2. With Claude Opus 5.5 as author, that is one family besides the author's, and the standing rule asks for two. This round has two, OpenAI and Google. It also reviewed the current proof index, which differs from round 10's copy by one clause ("and no claim on these pages depends on memory or timing"). The round is final. I checked every point for a claim wider than its evidence, or a claim the linked lines don't show, and found none, so the text doesn't change. Each point is answered below.

## openai/gpt-6.3-astra

1. Title, opening and `[sec:low]`. Kept.
2. W4/T7, "The clone gives the hub network reach only where ...". Declined. The same paragraph ends with the limit, "I sent no traffic: the test gateway had no upstream." "Network reach" names what the test showed: the clone on the lead's gateway, with a firewall the hub wrote.
3. S6, "I reproduced this on Qubes OS 4.3.2: the hub had no network and no birth egress, and the clone still sat on the lead's gateway with a firewall the hub had written." Declined. The sentence has 32 words, under the S6 limit of 35, and its two halves are the two observations of one run.
4. Reproduction and evidence. Kept.
5. Expected behaviour and cause. Kept.
6. Evidence placement and prototype. Kept.
7. W7/T2, "The proof page shows it." Declined. The sentence says where the anonymous-project gap is shown, because the text doesn't count that gap as a security issue and gives no trace of it.
8. Channel and closing question. Kept.
9. Disclosure and publication. Kept; POSTING.md items 1 and 7.

Choice (one issue, one design question): kept.

## ai-gateway/gemini/gemini-4-neon

1. T2/S3, splitting paragraph 1 and documents as subjects. Declined, as for the same point in earlier rounds. The security grounds and the reproduction summary have to stay in the first paragraph, which is where the checker looks for them. "The README gives the operator the firewall of a lead" names the source of the rule, which the link opens.
2. S4/T7, the test details in paragraph 2. Declined. They bound the precondition the paragraph states: in the test, the lead was the only managed qube on its gateway, and no traffic was sent. Astra asks in this round to keep that limit where it is.
3. W7, "Each step is documented on its own, and the proof page links them." Declined. "them" is the documented steps, a notional plural after "each step". The proof page links each passage.
4. Mentioning `test_a_clone_lands_where_its_source_is` (`tests/test_projects.py` lines 1280-1291) when weighing the options. Declined for this text. It's a further argument for an option, and the text leaves the choice of option to the maintainer. The test is in the maintainer's own repository, and a PR that changes the clone behaviour would meet it.
5. The note on the reverted run inside the prototype fold. Declined. The note says where that run is, and it belongs to the prototype's before-and-after.
6. Title length. Kept, as the critic allows; it keeps the distinction from a `--lead-clone` lead.
7. `TRACKER_SHA` and the S6 warning. Kept; POSTING.md items 1 and 7.

Verdict "ready"; choice kept.

## Checks

`style-check.txt`: 0 failures, 1 warning (the `Models used:` line). Proof page `lead-clone.md` and the proof index: byte-identical to this round's inputs, 0 failures.
