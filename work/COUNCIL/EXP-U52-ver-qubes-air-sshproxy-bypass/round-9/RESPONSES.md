# Responses to council round 9: EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: blocking (3 valid critiques, 2 blocking points, both from openai/gpt-6.3-astra, both on the shared proof index). ai-gateway/gemini/gemini-4-neon and the slot named anthropic/claude-fable-5-2, answered by claude-opus-5-5: ready after the non-blocking changes. The independent critiques are those of openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon. The round-9 text is kept as `issue-round-9.md`.

Both blocking points are right and are fixed in the index, which the qubes-salt-config report shares. I also took the points that correct a quote or a page. Round 10 confirms them.

## Blocking points (openai/gpt-6.3-astra)

1. T7/D6 row 9, the live-run row of the index named the released `relay-call` and agent for both tests. Fixed: "Real qrexec calls on a bare-metal Qubes OS 4.3.2 machine, under a hand-written policy. The gRPC calls went through the released v0.2.3 `relay-call` and `qubes-air-agent`. The SSH calls ended at a stub `ssh` that printed its arguments".
2. W4/T7, "The output of every command is unchanged" next to the listed replacements. Fixed: "Apart from the replacements above, the output of every command is unchanged, ...".

## openai/gpt-6.3-astra, non-blocking

1. W1/T7, the title. Declined, as in round 8.
2. T1/T2, moving the file path out of the opening. Declined: the opening names the file once, which the reader needs to know which policy is meant.
3. W9/T3, "Its transport was the SSH service". Declined, as in round 8.
4. S6/T3, the repeated references in the fix scope. Declined, as in round 8.
5. T5, the second "again" in the run-3 summary. Declined: wording only.
6. to 9. Evidence placement, final question, disclosure, repository norms. Kept.

## ai-gateway/gemini/gemini-4-neon

1. W7, "this script" on the proof page. Fixed: "The readme says that `init-qubes-air.sh` is not the current install entry ..." (readme.md lines 109-110 name that script).
2. T7, the live-run row of the index. Fixed, as blocking point 1.
3. S11 on line 142 of the proof page, and the spelling "licence". Fixed: the two document links carry their line ranges in the link text, without parentheses, and the page says "license".
4. The run 2 policy file. Fixed: the run 2 line of the proof page now links `traces/test-policy.run-2.txt` too.

## anthropic/claude-fable-5-2 slot (answered by claude-opus-5-5)

1. T7/W9, the header phrase was an unmarked translation. Fixed with your wording, as the plan promised the original with a gloss: "Its header says `唯一可信授权决策点 = 本地 dom0`, which means that the local dom0 is the only trusted authorization decision point."
2. The tagging sentences. Declined, as in rounds 6 and 8.
3. The comment on line 70. Declined, as in rounds 7 and 8.
4. The comments cited twice. Declined, as in round 8.
5. The expectation sentence. Declined, as in round 7.
6. The first sentence names only the skipped prompt. Declined: the opening states the effect that both the live run and the parser show for a service the file marks for confirmation, and paragraphs 4 and 6 give the `qubes.VMRootShell` results, which the priority judge already weighed.
7. Unfilled placeholders. Fixed in POSTING.md item 2: if the qubes-salt-config report is held or not posted, the judge deletes the line with `SALT_CONFIG_ISSUE_URL` before posting this one, and runs the style check again.
8. Council record. Recorded above.

Choice (the `Security:` prefix, issue first, plain paragraphs): kept.

## Checks

`style-check.txt`: 0 failures, 2 warnings (the title prefix and the `Models used:` line). Proof page `ssh.md`: 0 failures, 1 warning (the `Models used:` line). Proof index: 0 failures.
