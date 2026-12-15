# Responses to the confirmation round (round 6): EXP-U43-ver-qubes-mcp-lead-clone-issue

Writer: Claude Opus 5.5. Result: blocking (3 valid critiques, 4 blocking points). openai/gpt-6.3-astra: 2 blocking. ai-gateway/gemini/gemini-4-neon: 1 blocking. ai-gateway/gemini/gemini-4-carbon: 1 blocking. anthropic/claude-fable-5-2 returned no review (failed) and isn't counted.

All four blocking points concern the precondition sentence that round 5 added to paragraph 2 and to the proof page ("That is the case whenever the gateway of the lead is neither the birth egress of the hub nor on the worker list of a project."), and the sentence after it.

## Blocking points

1. "whenever" made a list of create rules into a full condition (Astra 2, Neon 1, Carbon 1). The critics showed three gaps: the hub's own enrolled network comes before the birth-egress file (birth.py 362-386), a hidden anonymous project's worker list is out of the hub's reach (policy line 76, services.py 1161-1162), and an existing non-lead managed qube on that gateway already gives the hub a writable firewall. Fixed by removing the condition in both places instead of trying to list every way the hub could get such a qube. Paragraph 2 now reads: "The clone gives the hub network reach only where the hub can't otherwise get a qube on that gateway with a firewall it can write. My test was such a case. The hub had no network, and in project `alpha` only the lead had one." The proof page has the same first sentence, followed by the test setup.
2. "In my test only the lead had a network." contradicted the setup, where the two anonymous projects used another gateway (Astra 1). Fixed: "The hub had no network, and in project `alpha` only the lead had one."

## Non-blocking points

openai/gpt-6.3-astra
1. Title, opening, classification, expected behaviour. Kept.
2. S6 in "The hub can't choose a gateway for a qube: ...". Fixed: "The hub may clear the network of a managed qube but can't give it a gateway. A gateway it names in a create must match the inherited birth egress." Both permalinks kept.
3. to 5. Configuration, reproduction, mechanism. Kept; "E2" now links the allow rule (lines 582-588).
6. Options, anonymous case, question. Kept.
7. W7 "the first result came back". Fixed: "After I reinstalled 1.2.0, the clone inherited `gw-lead` again."
8. Evidence and disclosure. Kept.

ai-gateway/gemini/gemini-4-neon
1. The scope of "only the lead had a network". Fixed, as blocking 2.
2. `_clone_network()` checks a hub clone. Fixed: "checks that network only for a hub clone that joins a project."
3. "it" in the anonymous-case sentence. Fixed: "I don't count that gap as a security issue."
4. "so it still protects the lead". Kept: the pronoun follows the subject of the main clause, as you noted.
5. The proof index said the checks were repeated after each install. Fixed: "After the second prototype it repeated only the name-probe checks."
6. The other round-5 changes. Kept.

ai-gateway/gemini/gemini-4-carbon
1. "can't otherwise get a qube on that gateway": the hub already runs commands in the lead, so what it lacks is a qube whose firewall it writes. Fixed in the issue and on the proof page: "a qube on that gateway with a firewall it can write".
2. "a network named in a create". Fixed: "A gateway it names in a create must match the inherited birth egress."
3. and 4. `_clone_network()` and the pronoun. Fixed, as Neon 2 and 3.
5. to 8. Channel, title, grounds, limits, folds and trade-offs. Kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
