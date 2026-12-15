# Responses to round 7: EXP-U43-ver-qubes-mcp-lead-clone-issue

Writer: Claude Opus 5.5 (ai-gateway-anthropic route from 21:19 UTC). Result: blocking (3 valid critiques, 10 blocking points). openai/gpt-6.3-astra: 3. ai-gateway/gemini/gemini-4-neon: 3. ai-gateway/gemini/gemini-4-carbon: 4. anthropic/claude-fable-5-2 returned no review (failed) and isn't counted. Several points were raised by two or three critics.

## Blocking points

1. "My test was such a case" and "the clone was the only qube of the hub on `gw-lead`" weren't backed by the setup record, which lists two other managed qubes of the hub without their network (Astra 1, Carbon 2). I checked the run driver: the script created `ai-hub-w1` and `ai-hub-whonix` in dom0 with `qvm-prefs <name> netvm ''` before `qmcp manage <name>`, `alpha` was created with `--network none`, and the anonymous leads were on `gw-tor`. Fixed: the proof index now records how the two qubes were created. Paragraph 2 reads "In my test the hub had no network and no birth egress, and the lead was the only managed qube on `gw-lead`." The proof page says "Project `alpha` listed no worker network, and the script created the two other managed qubes of the hub with no network. So the lead was the only managed qube on `gw-lead` until the clone inherited it."
2. "Rulebook E2 allows it the firewall of every other managed qube" ignored the earlier denies (Astra 2, Carbon 4). Fixed on the proof page: "Rulebook E2 allows it the firewall of the other managed qubes that no earlier rule refuses."
3. The model lines left out Gemini 4 Carbon, which delivered a valid review in round 6 (Astra 3, Neon 1, Carbon 1). Fixed in the issue and on the proof page.
4. "A network named in a create must match the inherited birth egress" on the proof page was broader than lines 903-912, which a proxy or `null` doesn't reach (Neon 2, Carbon 3). Fixed in both places: "An enrolled gateway the hub names in a create must match the inherited birth egress", and in the issue "An enrolled gateway it names in a create must match the inherited birth egress."
5. The proof page's anonymous-project section said the hub "gains nothing from a clone of one", which contradicted the main finding (Neon 3). Fixed: "This is not a security claim. A visible anonymous project is hidden from the network, not from the hub (see the design-document fold above), and by the README caveat quoted above a compromised hub already controls its lead. So the place of the clone outside the anonymity gate is not a separate break. Its network reach is the one the main section describes."

## Non-blocking points

The critics' non-blocking points repeat the blocking ones above, or ask to keep the opening, the reproduction, the options and the folds as they are. Kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page and index: 0 failures.
