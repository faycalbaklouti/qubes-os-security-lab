# PR text, round 4: responses (author: Claude Opus 5.5, 2026-12-15 ~17:15 UTC)

Result: `clean` (3 valid critiques, 0 blocking points: GPT 6.3 Astra and Gemini 4 Carbon "ready after the non-blocking changes", Gemini 4 Neon "ready"). Two critics found the same scope error in sentence 1, so the non-blocking changes below were applied, and round 5 confirms the text that ships.

## Applied

- Sentence 1, "when it starts or comes back to a net qube", leaves out the second table row (Neon, Carbon). Checked: in F2-5 the new qube is running with no net qube and is then connected to fw1 (`qvm-prefs "$NEW" netvm "$FW1"`, `scripts/10-f2.sh`). Fixed: "when it connects to a net qube that still has older rules for its address", which covers starting, coming back and a first connection.
- "to send them" refers across a paragraph break (GPT, Neon, Carbon). Fixed with GPT's direction: "Security grounds: even non-malicious software in the qube can send these packets, and it needs to control only its own traffic."
- The test setup is announced twice, and "on that system" refers back across a paragraph (GPT, Neon, Carbon). Fixed: the grounds keep "I reproduced these cases on bare-metal Qubes OS 4.3.2 with stock packages" (the "what was shown" part of D4.1), and the verification paragraph starts "The test ran with stock qubes-core-dom0 4.3.53, then with 4.3.53 rebuilt with this commit, then with stock again."
- No period after the proof link (Neon, Carbon). Fixed.
- The merge-check file is linked twice (Carbon). Fixed: one link. The sentence no longer has the commit as its subject (style-check T6): "4.3 is affected. A cherry-pick onto `release4.3` applies cleanly, and a merge with #1011 conflicts in `qubes/vm/mix/net.py` ([merge checks](...))."
- Fold 1: `blocked_from` and `blocked_to` now "give the times of the first and the last packet counted in the table, from the start of the case" (GPT); "the drop policy blocks `ok` too" in L1 (Neon, Carbon); "For each of the three arms" (Neon); "in the `scripts/` folder of the proof" and "the Debian 13 net qube (case D1 in the fifth fold)" (Carbon).
- Fold 5: "the last two only in the first two arms (stock, then with the fix)", and the long sentence is split (Neon, Carbon).

## Not applied

- Carbon: removing the entries would make the agent "abort loading and keep the old firewall chain in place". Rejected: in `qubesagent/firewall.py` at 573c5c05, `read_rules()` raises `RuleParseError('No \'policy\' defined')` (lines 122-123), and `handle_addr()` catches it, logs "Failed to parse rules for ..., blocking traffic" with a desktop notification and applies `[{'action': 'drop'}]` (lines 309-318). So "would make qubes-firewall report a parse error" is exact, and the linked lines are the ones that raise it.
- Carbon: the control sentence adds length (D2.5). Kept: GPT asks to keep it in every round, and it shows that allowed traffic passed, which a count of zero blocked packets alone doesn't.
- Neon: offer to rebase on #1011. Not added: it's ours, and the sentence states the conflict; an offer would be a T5 formula.
- GPT: the verification sentence "On bare-metal Qubes OS 4.3.2, I tested stock ..., rebuilt it with this commit, then reinstalled stock." Applied in substance (see above), worded without "rebuilt it", since qubes-core-dom0 was rebuilt, not the system.

`style-check --kind pr-body --sec`: 0 failures, 1 warning (S6 on the required one-sentence `Models used:` line). Body after TRACKER_SHA is filled: 61,487 characters.
