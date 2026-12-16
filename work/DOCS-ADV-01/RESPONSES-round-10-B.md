# Round 10, part B: answers (05-HIGH, 05-MEDIUM, 06-MEDIUM)

Author of the fixes: Claude Opus 5.5, written 15 December 2026, 23:40 UTC. One critic answered: GPT 6.3 Astra, three blocking points. Round 10 was the last round that the orchestrator allowed, so this part is held and is not in the published `docs.patch`. The fixes below are in the held patch `held/docs-held-A-D.patch` of the lane folder (`held/delta-round10-to-held.patch` shows them alone). No critic has reviewed them.

## Blocking points

| # | Point | Outcome |
|---|---|---|
| 1 | 05-MEDIUM: "If a restart happened anyway, save the rules again" would save `accept` for a named disposable whose inherited rules the restart replaced. | Valid. The last limit of the #999 proof says that after a restart `qubesd` "loads the default rule" for such a disposable. WORKAROUNDS.md section 4 offers re-saving (example B) only while the rules are still in memory. Fixed, in a new paragraph after the one on saving: "For a named disposable, check first with `qvm-firewall <vm> list` that its intended rules are still there. A restart can replace the rules that it inherited from its disposable template with `accept`, as [04-HIGH] describes. If that happened, set the rules again instead of saving them." |
| 2 | 05-MEDIUM: both command blocks query `sys-firewall`, though the page says that the qube's net qube enforces the rules. | Valid. WORKAROUNDS.md section 5 reads the net qube with `qvm-prefs "$VM" netvm`, and the #999 proof used a net qube named `test-fw`. The blocks stay byte for byte. A new paragraph before the first one says: "The commands on this page assume that the qube's net qube is `sys-firewall`. If it is another qube, replace `sys-firewall` in them with the name that `qvm-prefs <vm> netvm` prints." |
| 3 | 05-HIGH: "The bare-metal host has none", about an analog microphone, is not in the sources. | Valid. Trace 57 and the old page say only that the host used the PipeWire `Dummy Output` "rather than an analog hardware microphone". Fixed: "Not tested. The bare-metal host used the PipeWire `Dummy Output` (`auto_null.monitor`) instead, and dom0 played marker audio into it." |

## Non-blocking points

- 05-MEDIUM, "8 s after expiry": now "8 s after the ICMP rule expired". In case B of the proof the template had a rule that accepted ICMP for 150 s.
- 05-MEDIUM, "The two files that `qubesd` runs": now "The two changed files that `qubesd` runs", and "The final backport ..." starts a new paragraph. In `backport-equivalence.txt`, `qubes/firewall.py` and `qubes/vm/mix/net.py` have the same blobs in both revisions, and only a test file differs.
- 05-MEDIUM, the model line: now "lists the models it recorded for verification, the patch, the reviews, the logs and the text". The proof's own line (line 192) leaves three test lines unattributed.
- 05-HIGH, "must print `0`": the page now adds "After the restart, the key prints `0` or no longer exists.", as the comment of the preserved block says (`# expect 0 or non-existent`).
- 06-MEDIUM, the three net qubes in one sentence: kept, as the critic advises.
- The four round-9 points: resolved, no change.
- 05-HIGH and 05-MEDIUM, structure and folds: kept.
- 06-MEDIUM, the branch table, the typography and the split between live and harness results: kept.
- 06-MEDIUM, the style-check failure on audit IDs: they are in the comments of a preserved command block, which stays byte for byte. SUMMARY.md lists it.
