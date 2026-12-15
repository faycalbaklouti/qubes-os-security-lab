# Round 2 responses

Plan and first patch (`wipB1`) by Claude Fable 5.2. These responses and the revision (`firewall-drop-on-leave`, commit f20ebd3f, tree e3f3a755) were written by Claude Opus 5.5: the session moved from Fable to Opus after provider failures on 15 Dec (not a refusal), and the item records it.

Diff against `main` (`git diff --shortstat`): round 2 judged `wipB1` on a9419362, 2 files, 84 insertions, 5 deletions. The revision is on fb2b66d8 (one new commit on `main`, in `qubes/tests/integ/misc.py` only): 2 files, 134 insertions, 6 deletions; `qubes/vm/mix/net.py` +30/-6, tests +104. The growth is the answer to the blocking points below: the paused-branch drop and the condition on the replay (2 lines each), the two QubesDB guards (8 lines), and tests for a failed detach, the paused change with its replay, IPv6, and the two QubesDB failures (about 50 test lines). Every added branch has a test that fails without it (mutation arms below).

All three critics chose B (qubesd only) and option 2 (comment on #6733, `Related to` in the PR). Kept.

## openai/gpt-6.3-astra

1. BLOCKING, the drop precedes a detach that can fail, and the deferred replay drops the destination. **Fixed in the owner.** For a running qube the drop is now written after `detach_network()` returned, so a failed detach aborts the change with the old rules still published. For a paused qube it is written in the paused branch, on the net qube it leaves at that moment, because the detach itself is deferred. The replay (`apply_deferred_netvm()`, `deferred_from` set, not paused) writes no drop: the net qube it left already got one at the paused-time change, and `self.netvm` is the destination. Tests: `test_147_netvm_change_firewall` sub-tests "failed detach keeps the rules" and "changing netvm while paused" (the destination's `reload_firewall_for_vm` is called once, with the qube's rules only). Arms: M1 (drop before detach) fails the first, M2 (drop also on replay) fails the second ("Called 2 times"), M3 (no paused drop) fails the second.
2. BLOCKING, an unavailable QubesDB on `main` gives `AttributeError`, and a failed write must not abort shutdown cleanup. **Fixed in the owner, the way `main` already does it.** `reload_firewall_for_vm()` returns when `self.untrusted_qdb is None`, as `qubes/ext/audio.py` and `qubes/ext/block.py` do; the block one came with QubesOS/qubes-core-admin#982, merged on 11 Dec, where ben-grande and marmarek asked that errors from a connected QubesDB stay real errors and only a not-yet-connected handle is skipped. The shutdown handler catches `qubesdb.Error` around its one call and logs a warning, the form #982 used for "Cannot watch QubesDB" (`qubes/vm/qubesvm.py` L1358-1363). No `AttributeError` is caught. Tests: `test_181_shutdown_firewall` sub-tests "netvm QubesDB fails" (a write raises `qubesdb.Error(104)`; the handler returns and logs once) and "netvm QubesDB not connected" (`qubesdb.QubesDB` raises `Error(111)`). Arms: M5 fails with `AttributeError: 'NoneType' object has no attribute 'rm'`, M6 with `qubesdb.Error: (104, 'reset')`. R08 and S01 stay in the live run. Reproduction status: E7 shows this error class on stock for writes to a net qube that is shutting down; R08 on the earlier build (drop before the detach loop, no guard) hit no error in 11 rounds, so the live run adds kills 0.2 to 1.0 s into the net qube's shutdown, and the guard's warning in the qubesd journal will show whether the path is reached.
3. BLOCKING, packet count wording. **Accepted for the texts.** "The uplink saw 266 to 629 blocked packets per run over 2.44 to 5.83 seconds" (totals 266, 280, 629, 522 of F2-2 to F2-5); the per-destination counts go into the folds, and the verification text names the delayed DNS answers.
4. Wording of B's cost. **Accepted:** "qubesd replaces the rules for each address with a drop policy".
5. A and E alone. **Agreed;** the shared-interface case stays a tracker note.
6. C and D. **Accepted:** "a released agent reports a missing policy at each reload while the address is still listed".
7. Address guard order. **Accepted in part.** The address is now compared before `other.is_running()`, so libvirt is asked only about a qube with the same address. Not adopted: comparing only the address of the current family. `ip in (other.ip, other.ip6)` keeps one expression instead of a second copy of `vm.ip6 if addr_family == 6 else vm.ip`; the extra cost is a feature lookup per connected qube, no I/O.
8. Startup wording. **Accepted:** "At `domain-start`, qubesd publishes the new qube's rules again. Traffic can stay blocked until the worker applies them."
9. Test strength. **Fixed:** `test_181` compares the whole QubesDB content before and after with another qube on the address, and the exact `{signal, policy=drop}` content otherwise; `test_147` compares the published subtree with exact keys and deletes the signal key before the change, so a missing signal write fails.
10. Unit and live evidence. **Accepted:** unit arms run on `main` only; the live package is v4.3.53 plus the commit, backported (`main` calls `update_qdb_netvm_entries()`, the tag `create_qdb_entries()`); cherry-pick checked on `release4.3`; overlap checked with our open #1011, #1029, #999, #1015, #1036 and #1000.
11. Exposure in the visible text. **Accepted:** "The released Linux agent accepts the drop policy"; Mirage and preloaded disposables stay unverified in the proof; L1 was measured on the earlier build (still open, 2.25 s) and is measured again on the final package.
12. Exclusions. **Agreed.**
13. Security wording. **Accepted:** "A malicious qube can send traffic through its net qube that its new firewall rules forbid."
14. Subject. **Accepted in substance, without the prefix:** `Publish drop-all firewall rules when a qube disconnects` (55 characters). Gemini's count (17 of the last 19 human commits on `net.py` have no prefix) decides the prefix.
15. Short PR and comment. **Accepted.**

## ai-gateway/gemini/gemini-4-neon

1. BLOCKING, drop before detach and on the replay. **Fixed as point 1 above.** A no-op assignment of the same net qube is not excluded: on stock it detaches and re-attaches the interface (`on_property_pre_set_netvm` and `on_property_set_netvm`), so the address really leaves and comes back, and the drop makes the new interface wait for its rules like a fresh connection. Rejected as a separate condition for that reason.
2. BLOCKING, `qubesdb.Error` and the missing handle. **Fixed as point 2 above.**
3. Test assertions, signal key, IPv6, reset to default. **Fixed for the first three:** exact values, the signal key removed before the change, and the IPv6 address of an IPv6-enabled net qube dropped when the qube moves to an IPv4-only one. Reset to the default goes through the same handler (`on_property_pre_reset_netvm` fires `property-pre-set:netvm`), so it is a live case (R11, and the global `default_netvm` change below), not a second unit test (`qubes-code-quality` C4.3).
4. Cross-family lookup. **Answered in point 7 above.**
5. Commit subject. **Fixed** (point 14).
6. Why drop-all and not removal. **Fixed:** last sentence of the commit body, and the PR text.
7. Prose defects of PLAN.md. **Accepted;** the texts are written from the fact list, not from PLAN.md.
8. The #6733 comment. **Accepted:** "Affects 4.3." first, the race in one sentence with the malicious qube as subject, PR and proof links, the parenthesised disclosure.
9. Live coverage of `default_netvm` and of an unpause after a deferred change with a hostname rule. **Accepted:** R14 (global `default_netvm` change with running default clients) and R15 (pause, netvm change, unpause with a hostname rule) are added to the live run; full CI on `main` and on the branch.

## anthropic/claude-opus-5-5

1. Move the shutdown call below the detach loop; more R08 cases. **Fixed** (below the loop, and guarded). Added live: a net qube with a running client restarted while its own net qube shuts down. `qvm-shutdown --all` is not run because the host is shared with other lanes.
2. The stronger compatibility fact. **Accepted:** `qdb_entries()` of an empty rule list is exactly `{"policy": "drop"}` (`Firewall.policy` is always drop), so every agent already handles this rule set.
3. Two more callers. **Accepted:** R14 and R15 (above). The replay no longer writes a drop.
4. Detach failure after the drop. **Moot:** the drop now follows the detach.
5. Test fixtures. **Fixed:** `_qdb_connection` set directly, no class property patch; `other.netvm` set explicitly in `test_181`.
6. Qubes stopped before the update. **Accepted** for the limitation sentence.
7. Visible text. **Accepted:** the busy-worker case and Mirage visible, preloads in the fold.
8. Posting order. **Accepted:** PR first, then the #6733 comment with the PR link.
9. Prose. **Accepted.**
10. Docstring. **Fixed:** ":param bool attached: :py:obj:`False` when the vm stopped or leaves this netvm, to publish a drop-all rule set instead of its rules".

## Mutation arms on the revision (`work/arms-wipC.json`, `work/ci-out/arm-wipC-*`)

| Arm | Change from the fix | Result of `qubes/tests/vm/mix/net.py` |
|---|---|---|
| A0 | `main`'s `net.py`, new tests | test_147 and test_181 fail |
| A1 | the fix | 15 passed, 1 skipped |
| M1 | drop before the detach | test_147: rules replaced after a failed detach |
| M2 | drop also on the replay | test_147: destination reloaded twice |
| M3 | no drop while paused | test_147: old net qube keeps the rules |
| M4 | no shared-address check | test_181: the running qube's rules replaced |
| M5 | no unconnected-handle check | test_181: `AttributeError` |
| M6 | no `qubesdb.Error` catch | test_181: `qubesdb.Error (104)` |

## Shape check warnings on tree e3f3a755

- size, 36 changed non-test lines: the drop needs one call at each point where a qube leaves its net qube, and the shutdown path needs the two guards; the rule writing reuses the existing loop.
- test-ratio 3.4 (74 test lines): five separate behaviours of the commit message, each failing without its part (table above).
- same-stmt, three calls of `reload_firewall_for_vm(self, attached=False)`: they are the three leave points (shutdown, a netvm change while paused, after a running qube's detach) of one owner function; a single call would need the pre-set handler restructured beyond the fix.
