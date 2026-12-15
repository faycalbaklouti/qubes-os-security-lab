# Round 3 (shape) responses, REV-999-SHAPE

Author of the patch and of these answers: anthropic/claude-fable-5-2 (lane REV-999-DEDUP). The round is clean:
three valid critiques, no blocking point, three times `ship`. It ran on the patch of the final commit, whose
message was amended after round 2 and whose tree is the one round 2 reviewed. No point below changes the patch.

| | commit | tree | patch sha256 | `git diff --shortstat` against main `54618967` |
|---|---|---|---|---|
| Round 3, and what ships | `b9dea620aa5313c03e1ee24a959e08c4feabbf35` | `66e8a93b8dc23cb6823d4fa5112b6f765243a8ed` | `5fd893c07c6667e48900d2c842d4e83248dc742f789aae3d38c28db5d2a3f16e` | 4 files changed, 111 insertions(+), 14 deletions(-) |

Evidence paths are relative to the lane dir `/srv/qubes-lab/runs/completion-20261212/REV-999-DEDUP/`.

## openai/gpt-6.3-astra (verdict: ship)

Blocking: none.

Non-blocking, all of them "keep": the smallest fix and its two guards, the owner of the state and the second
traversal in `save()`, the reused helpers and fixtures, no deletion (`test_010` and `test_190` each catch a
regression that no other test catches), the behaviour beyond the symptom, and the three edits of `test_006`.
REJECTED (no change): none asked. The critic checked the tree hash and the patch's SHA-256 against the record and
read the recorded test results without rerunning them. The results it read are in `logs/unit/arms/run.txt`: 5
failures on main's code, 70 passed on the commit.

## anthropic/claude-opus-5-5 (verdict: ship)

Blocking: none.

Non-blocking

1. The last assertion of `test_190_domain_load_firewall_broken` (`qubes/tests/vm/mix/net.py:425-427`) tests main's
   existing behaviour; keep it only because it is the one assertion that catches a fallback to the default rules.
   REJECTED (no change): kept for that reason (`logs/unit/arms/domain-load-defaults.txt`).
2. A qube loaded at start and later edited through `admin.vm.firewall.Set` has two timers for one expiry; no change.
   REJECTED (no change): none asked. `logs/probe-stacked-timers.txt` shows the same two timers and the same events on
   main and on the commit, and the live stock run shows main's stacking too: three timers of one removed qube failed
   at the same second (`proof-for-publish/.../logs/live/journal-firewall-lines-1-before-stock.txt`).
3. The handler also runs in offline loads; no change. REJECTED (no change): none asked.
4. `test_006` depends on wall-clock sleeps; keep it and watch for flakes. REJECTED (no change): none asked. 30 of 30
   runs passed on the final commit with a load average of 10 on 16 CPUs (`logs/repeat-test006.txt`).

Points from its numbered answers

5. Nothing tests the handler's working path at unit level, where a valid file with an expiring rule gets a timer
   through `domain-load`. REJECTED (no change): true, and a removal-only round cannot add it. The two links are
   tested separately (`test_190_domain_load_firewall_broken` fails when the handler is removed,
   `test_008_load_auto_expire_rules` fails when `load()` does not schedule), and the whole path ran live: the
   rule of a qube left the net qube 0.02 s after its expiry, 97 s after a qubesd restart. `NOTES.md` lists the
   missing unit test under "Decisions a reviewer might question".
6. `admin.vm.firewall.Get` stops returning a rule once it expires. REJECTED (not a change): it already did. The
   method lists `rule.api_rule` and skips `None` (`qubes/api/admin.py:2347-2348`), and `Rule.api_rule` returns
   `None` for an expired rule on main (`qubes/firewall.py:388`). The critic's round-1 answer said the same.
7. `fw.rules = list(rules)` stays; this corrects the critic's own round-2 point. Agreed: `logs/probe-test006.txt`.
8. The critic could not run `qubes/tests/vm/mix/net.py` on the lane host (a `TypeError` from the test base class
   there). It runs in the Fedora 41 container the lane uses, as in CI: 70 passed in both modules
   (`logs/unit/arms/fix.txt`).

## ai-gateway/gemini/gemini-4-neon (verdict: ship)

Blocking: none.

Non-blocking

1. `test_010_auto_expire_removed_vm` calls the private callback directly; leave as it is. REJECTED (no change):
   left as it is.
2. The last three lines of `test_190_domain_load_firewall_broken` pass on main; optionally delete them. REJECTED
   (no change): kept, as in point 1 of the previous section. Two critics call the lines optional and one asks to
   keep them; no maintainer comment speaks for either side, so the evidence that they can fail decides.
