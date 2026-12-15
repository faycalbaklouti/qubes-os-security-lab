# Responses to the arbiter round (round 5): EXP-U43-ver-qubes-mcp-lead-clone-issue

Writer: Claude Opus 5.5, revising Claude Fable 5.2's text. Arbiter critics: openai/gpt-6.3-astra (1 blocking), ai-gateway/gemini/gemini-4-neon (0 blocking, ready after non-blocking changes), anthropic/claude-fable-5-2 (0 blocking, ready after non-blocking changes).

## The arbiter's answer on each open point, and what I followed

| Open point from round 4 | Astra | Neon | Fable | Followed |
|---|---|---|---|---|
| 1. Security classification `[sec:low]` | maintainer would reject; use `[bug:low]` | settled | settled, "no withdrawal" | keep `[sec:low]`, see below |
| 2. A8 wording | settled | settled | settled, shorter wording | Fable's wording, with "so it still protects the lead" kept from Astra |
| 3. `qmcp check` sentence | settled | settled | settled | no change |
| 4. Title term | settled | settled | settled | no change |

Point 1. The skill says that where critics disagree, the evidence of the maintainers' preference decides, not the vote count. Two arbiter critics from two families held that the maintainer would accept the grounds; the evidence they cite is the maintainer's own: "netvm change is operator-only; null (disconnect) is permitted" (services.py 555-557, which covers every managed qube, the unassigned clone included), and the 1.2.0 changelog, which says of proxies that they must never give the hub "a gateway it could not put a qube on directly" (CHANGELOG.md 47-50). Astra's counter-evidence, CLAUDE.md 1170-1172 (for the hub, the clone source decides the clone's network), shows that the inheritance is designed; it doesn't show that the hub is meant to gain a gateway it can't otherwise use, and the text asks exactly that ("is the current behaviour intended?"). The tag also comes from the cross-family review of the finding (EXP-U43-XFAM), which the lane brief fixes. So `[sec:low]` stays, and Astra's dissent is recorded for the judge and the priority judge. I took Astra's expected-result point in substance: "I expected the limit on the hub's gateways to cover a clone too."

## openai/gpt-6.3-astra, non-blocking

1. Opening sentence 2. Kept "so the hub controls its firewall": the mechanical grounds check needs a control statement in paragraph 1.
2. "Without the clone the hub can't put a qube on that gateway" read as universal. Fixed: "The hub can't choose a gateway for a qube: it may only clear the network of a managed qube, and a network named in a create must match the inherited birth egress", and "A clone of a lead can give the hub such a gateway."
3. Impact stated as an observation. Fixed: "So the clone can add only network reach beyond the lead's firewall. I sent no traffic: the test gateway had no upstream." The proof page says "can add" too.
4. The abbreviated project command. Fixed with the full command, in its own code block (Fable's point 6).
5. "Each step is documented on its own, and the proof page links them." Kept: the design-document links are only on the proof page, so the sentence says where they are; Fable counts the admission among the decisions the maintainer would agree with.
6. The anonymous case. Fixed with your structure: "For a visible anonymous project, the clone also stays outside the anonymity gate. Of the three options, only a refusal avoids that, and the prototype refused that one clone."
7. Options, question, folds, disclosure. Kept.

## ai-gateway/gemini/gemini-4-neon, non-blocking

1. The permalink for the create rule and "its". Fixed: lines 903-912, and "the inherited birth egress".
2. "its clone". Fixed: "the clone still sat on the lead's gateway".
3. "it" in the reach sentence. Fixed: "only where the hub can't otherwise get a qube on that gateway".
4. The wh-cleft. Fixed: "So the clone can add only network reach beyond the lead's firewall."
5. "It logged" after the table. Fixed: "The script logged".
6. The causal order of the mechanism. Fixed: "puts a clone of a lead in no slot, so the clone lands in no project. Every clone takes the network of its source, and `_clone_network()` checks that network only for a clone that joins a project."
7. The heavy subject in the anonymous case. Fixed, as Astra 6.

## anthropic/claude-fable-5-2, non-blocking

1. The grounds overstatement. Fixed, as Astra 2.
2. The precondition understated. Fixed: "That is the case whenever the gateway of the lead is neither the birth egress of the hub nor on the worker list of a project. In my test only the lead had a network." The code allows the hub a create on a project's worker networks or, in its own slot, its birth network (CHANGELOG.md 47-50), so the condition names both.
3. A8 wording. Fixed: "Rulebook A8 stops the hub from writing the firewall of a qube tagged `qmcp-lead`, so it still protects the lead. The clone has no such tag, and E2 allows the write."
4. The mechanism. Fixed, as Neon 6.
5. The expected sentence. Fixed, as point 1 above.
6. Paragraph 2 repetition. Fixed, as Neon 4.
7. The elided command. Fixed with the full command; `192.0.2.1:443` is the documentation address the test used (`--model` in the run driver).
8. The options paragraph. Split into three paragraphs: options, the anonymous case, the question.
9. "tag" to "badge". Fixed: "would probably need its own badge".
10. The second fold. Fixed: "After I reinstalled 1.2.0, the first result came back. The proof page has that run."
11. The design document's rule. Added to the proof page fold: CLAUDE.md line 456 and lines 1166-1169.
12. The preference. Fixed: "I'd take the second, which has a precedent:".
13. Decisions to keep, trade-offs, posting gate. Kept as advised.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.

The text changed after the arbiter round, so round 6 checks only these changes; the judge posts the round-6 artifact.
