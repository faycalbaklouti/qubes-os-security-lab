# Round 3 responses

Revision and responses by Claude Opus 5.5 (provider fallback from Fable on 15 Dec, as in round 2). The third critic was configured as Claude Fable 5.2 but ran on Claude Opus 5.5 (SUMMARY.md, "actual"), the model that wrote this revision; its points are answered below, but it is not counted as an independent review. The two independent critics (GPT 6.3 Astra, Gemini 4 Neon) both blocked.

Diff against `main` fb2b66d8 (`git diff --shortstat`): round 3 judged f20ebd3f, 2 files, 134 insertions, 6 deletions. The revision 36f96796 (tree 1de1c83f) has 2 files, 135 insertions, 5 deletions: `qubes/vm/mix/net.py` +37/-5, tests +98. The non-test code grew by 6 lines because the departure policy now has its own method (GPT point 1); the tests shrank by 6 lines (GPT point 3).

## openai/gpt-6.3-astra

1. BLOCKING, a QubesDB error from the drop after a successful detach aborts the netvm change. **Fixed in one place.** The three departure points now call `clear_netvm_firewall()`, a method of the qube that holds the departure policy: it skips a net qube whose QubesDB isn't connected and logs a `qubesdb.Error` ("Cannot publish drop-all firewall rules") instead of raising it. A netvm change therefore goes on as on stock, where the next write to the same QubesDB (`oldvalue.reload_connected_ips()` in `property-set:netvm`) fails the same way. Publishing a qube's ordinary rules still raises. Test: `test_147` sub-test "QubesDB error does not stop the change" (`rm` raises `qubesdb.Error(104)`; the change completes and one warning is logged). Arm M6 fails it.
2. BLOCKING, the unconnected-handle return changes ordinary firewall updates. **Fixed:** `reload_firewall_for_vm()` starts as on `main` again (`if not self.is_running(): return`); the check for a missing handle is in `clear_netvm_firewall()` only. Test: `test_181` sub-test "netvm QubesDB not connected". Arm M5 fails it with `AttributeError`.
3. BLOCKING, test ratio. **Fixed:** 70 test code lines for 24 non-test lines (2.9), `style_check.py --kind shape` reports it as INFO. The replay check is a three-line spy, the patches fit one line, and the "setting netvm to none" sub-test went in round 2 (same path as "changing netvm"; the IPv6 assertion pins the placement).
4. Three departure points with one error policy. **Done** (`clear_netvm_firewall()`).
5. Comment on the replay condition. **Added:** "for a deferred change, the old netvm was cleared when the change was made, and self.netvm is already the new one".
6. Shared addresses. **Kept as recommended.** The family-specific comparison is not adopted: the existing loop offers no concise form for it (you say a helper isn't warranted).
7. Rule publication. **Kept as recommended.**
8. Warning wording. **Done:** "Cannot publish drop-all firewall rules: %s", qube logger, deferred formatting.
9. Parameter documentation. **Done:** "when the VM stops or leaves this netvm".
10. Test placement and coverage. **Kept.**
11. Replay assertion. **Changed:** during the replay the test spies on `clear_netvm_firewall()` and asserts it isn't called, which allows ordinary reloads of the destination and rejects only a drop.
12. Failure tests. **Named after what they inject:** "QubesDB error does not stop the change" (an `rm` failure) and "netvm QubesDB not connected".
13. Subject and trailer. **Kept.**
14. to 18. Commit body. **Rewritten:** main clause first; the waiting time in its own sentence with its reason; present tense; "when the qube stops or changes its netvm" (covers the paused change); "Removing the entries instead would make them report a missing policy"; the limitation "The old rules can still apply if qubes-firewall is busy for the whole time the qube is away." `style_check.py --kind commit-msg`: 0 failures, 0 warnings.
19. Verification scope. **Recorded:** full CI on `main` and on the branch (same 50 environment failures, pylint 10.00, mypy and black clean), mutation arms on the final tree, and the live run on the installed package before, with and after the change (SUMMARY.md and the proof folder).

## ai-gateway/gemini/gemini-4-neon

1. BLOCKING, the compatibility sentence and the paused case. **Fixed** (GPT 14 to 18): the sentence now says only "report a missing policy", which holds for removed entries and for a still-listed address alike, and the trigger is "stops or changes its netvm".
2. BLOCKING, D0 rules in the body. **Fixed** (same rewrite). The checker reports 0 warnings; its INFO notes are the "That" and "This" pronoun links, which point at the previous main clause (W7), and one passive whose agent is the user.
3. Clear before writing `deferred-netvm-original`. **Not needed now:** `clear_netvm_firewall()` doesn't raise a QubesDB error, so the paused branch can't stop between the two steps; the order (record the deferral, then clear the net qube being left) stays.
4. Warning wording. **Done** (GPT 8).
5. Cross-family lookup. **Rejected, as in round 2:** a family-specific comparison needs a second copy of `vm.ip6 if addr_family == 6 else vm.ip` or a new loop header over attribute names, which changes a line `main` has; comparing an address with the other family's address is always false, and the extra lookup is a feature read without I/O. GPT accepts the current form (point 6).
6. Sub-test isolation. **Fixed:** "failed detach keeps the rules" is now the last sub-test, so its side effect can't reach another one.

## anthropic/claude-fable-5-2 (ran on claude-opus-5-5)

1. and 2. Commit body. **Done** (GPT 14 to 18), including "on that netvm" for the vague "there".
3. Limitation in the commit. **Added** (one sentence).
4. Comment for the unconnected-handle return. **Moot:** the check moved into `clear_netvm_firewall()`, where it reads as "no QubesDB to write to".
5. Warning text. **Done.**
6. Comment on the replay condition. **Done.**
7. Assign-then-overwrite. **Changed** to `if attached: ... else: entries = {"policy": "drop"}`.
8. The not-connected sub-test asserts nothing. **Kept as is:** it fails without the check (M5); an extra assertion would only restate the fixture.

CHOICE (all three): B with option 2. Kept.
