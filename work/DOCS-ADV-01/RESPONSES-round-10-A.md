# Round 10, part A: answers (00a-HIGH, 01-HIGH, 02-HIGH, 04-HIGH)

Author of the fixes: Claude Opus 5.5, written 15 December 2026, 23:40 UTC. One critic answered: GPT 6.3 Astra, two blocking points. Round 10 was the last round that the orchestrator allowed, so this part is held and is not in the published `docs.patch`. The fixes below are in the held patch `held/docs-held-A-D.patch` of the lane folder (`held/delta-round10-to-held.patch` shows them alone). No critic has reviewed them.

## Blocking points

| # | Point | Outcome |
|---|---|---|
| 1 | 02-HIGH: "They are disabled when `gui-default-override-redirect` or, per qube, `gui-override-redirect` is set to disabled" hides that a qube's own setting wins over the default. | Valid. Fixed: "The qube's own setting `gui-override-redirect` decides first. A qube without it follows `gui-default-override-redirect` of its GUI qube, which is dom0 by default. Only the value disabled protects the qube, and by default neither setting exists." Sources: WORKAROUNDS.md section 18.2, "A qube is exposed unless its own line says `disabled`, or its line says "not set" and the global default is `disabled`", and the `qvm_start_daemon.py` note in the same section. |
| 2 | 04-HIGH, lead and step 4: "as soon as the Qubes daemon restarts" and "The qube then silently allows all outbound traffic" suggest that a running qube loses enforcement at once, but both tests started the qube after the restart. | Valid. Trace 10 runs `qvm-shutdown --wait k2-named` before `systemctl restart qubesd` and `qvm-start k2-named` before the request that got `HTTP=200`. The proof of 14 December lists "What the firewall qube enforces for a disposable that keeps running across the qubesd restart" as not shown. Fixed: the lead says "when the Qubes daemon restarts", "When the qube starts after that, it silently allows all outbound traffic" and "reached an external listener when it was started after the restart". Step 4 says "The next time the qube starts, its net qube gets that rule" (proof: `0000 = action=accept` in the firewall qube's QubesDB once the qube starts) and "A named disposable that keeps running across the restart was not tested." The evidence row says "resets to `0 accept` and, started again, reaches the network". The folder README of part C now says "Started again, it leaked outbound HTTP packets". |

## Non-blocking points

- All four pages, the page structure: kept, as the critic advises.
- 00a-HIGH, the precondition, the terms and the dated package history: kept.
- 01-HIGH, the round-9 corrections and the folded analysis: kept.
- 02-HIGH, "without its colored border" and the limit on the unstaged imitation: kept.
- 04-HIGH, the workaround before the details, "unnamed" and the sentence after the preserved block: kept.
- 00a-HIGH, the style-check failure on the audit ID `M5-01`: it is inside a preserved trace, which stays byte for byte. SUMMARY.md lists it for the publisher.
