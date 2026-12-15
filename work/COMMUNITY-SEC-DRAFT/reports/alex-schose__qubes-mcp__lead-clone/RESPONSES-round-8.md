# Responses to round 8: EXP-U43-ver-qubes-mcp-lead-clone-issue

Writer: Claude Opus 5.5 (ai-gateway-anthropic route). Result: blocking (3 valid critiques, 3 blocking points). openai/gpt-6.3-astra: 2. anthropic/claude-fable-5-2: 1. ai-gateway/gemini/gemini-4-neon: ready.

## Blocking points

1. "For a visible anonymous project, the clone also stays outside the anonymity gate" holds only outside installation-wide anonymous mode, where the gate also judges the hub's qubes (README line 172) (Astra 1). Fixed: "Outside anonymous mode, the anonymity gate also misses the clone of a visible anonymous project's lead." The proof page's anonymous section now says "The installation in the run was not in anonymous mode, where the gate also judges the qubes of the hub." The trace shows the clone without `qmcp-anon`, which anonymous mode would have given it.
2. The heavy subject "An enrolled gateway it names in a create" (Astra 2; Fable's non-blocking S2 point). Fixed in both places: "When the hub creates a qube, any enrolled gateway it names must match the inherited birth egress."
3. The proof page said A8 "denies the hub the firewall" of a lead; A8 denies only writes, and the hub may still read it (Fable). Fixed: "Rulebook A8 stops the hub from writing the firewall of a qube tagged `qmcp-lead` (lines 141-147). The hub may still read it. Rulebook E2 allows that write for the other managed qubes that no earlier rule refuses (lines 582-588)."

## Non-blocking points (anthropic/claude-fable-5-2)

1. and 2. Round-7 corrections and links confirmed. No change.
3. to 6. Channel, opening, precondition, reproduction. Kept.
7. Paragraph 2 repeated paragraph 1. Fixed: "In my test the lead was the only managed qube on `gw-lead`."
8. S2. Fixed, as blocking 2.
9. "the two other managed qubes of the hub" had nothing to refer to on the page. Fixed: "the hub's two managed qubes, `ai-hub-w1` and `ai-hub-whonix`,".
10. The gate command wasn't shown as run. Fixed: "The script then ran two commands in dom0, the second as the dom0 user:" with `su - user -c "qmcp gate"`.
11. Optional precedent for the refusal (a proxy is never cloned). Not added: the text already offers three options with their costs, and the maintainer's own comment is a click away.
12. to 14. Trade-offs. Kept.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line. Proof page: 0 failures.
