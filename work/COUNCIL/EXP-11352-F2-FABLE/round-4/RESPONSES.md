# Responses to round 4 (patch `final.patch`, commit 36f96796)

Round 4 judged the patch written by Claude Opus 5.5 while Claude Fable 5.2 was unreachable (03:09 to 04:03 UTC on 15 Dec). Claude Fable 5.2 wrote the patch again from current `main` (fb2b66d8) at 09:54 UTC (commit aa217c30, tree d0e84af4), taking in the points below. Claude Opus 5.5 wrote these responses and the new commit message at 10:20 UTC, after Fable became unreachable again; the 15 Dec rule names Opus 5.5 as the writer while Fable is constrained. Round 5 judges the result. No point was blocking.

## openai/gpt-6.3-astra

- Name `clear_netvm_firewall()` reads as clearing the net qube's whole firewall: accepted, fixed in the owner. The method is now `block_in_netvm()`: it blocks this qube's addresses in its netvm. Kept on the leaving qube, as asked.
- Keep the three calls, their order and the replay condition: kept. The replay condition is now `newvalue != self.netvm` (both kinds of deferred change have `self.netvm` as the new value at replay), with the comment "self.netvm is already the new netvm when a deferred change is applied".
- Keep the narrow handler and the qube logger: kept (`qubesdb.Error` only, `self.log.warning`).
- Keep the `attached=False` reuse and the comparison: kept.
- Keep both tests: kept, reworked in the same fixtures (`TestQubesDB`, `setup_netvms`). `test_147` now checks first that a failed detach leaves the rules in place; the QubesDB error case moved to `test_181`, beside the other shutdown cases. Three arms and ten one-change mutants in `work/arms-fable.json`: both tests fail on `main`'s `net.py`, all pass with the fix, and each mutant fails the test that covers it.
- Commit body, "net qube" instead of `netvm`: rejected for the commit message. This file's history uses `netvm` as the noun in subjects and bodies (plan-evidence E9: "Fix deferred netvm detachment", "Enable changing netvm when old netvm is halted"). The PR text and the comment on #6733 say "net qube".
- Commit body, W7/S3 sentence: fixed. The message was written again from the final diff; the sentence is now "Those rules then filter the next qube that connects with the address until qubes-firewall has loaded its own rules."
- Keep cause, compatibility, shared address and limitation in the commit: kept.

## ai-gateway/gemini/gemini-4-neon

- Stray line break in paragraph 2: fixed (new message, one block per paragraph, wrapped at 72).
- W7 pronoun after `qubes-firewall`: fixed, as above.
- Precision: a netvm set to none, "a qube without rules", the limitation only for a returning qube: fixed. The message now says "When a qube stops or its netvm changes", "the drop-all rule set that qubesd writes for an empty rule list", and "If a qube with that address connects before qubes-firewall has processed the drop-all rules".
- Name and public visibility: name fixed. Kept public like the neighbouring `attach_network()` and `detach_network()`; `test_147` patches it by name, which a leading underscore would turn into a test on a private name (qubes-code-quality C4.3).
- Return before `import qubesdb`: partly taken. The `self.netvm is None` return now comes before the `try`. The import stays at the top of the method: it has no effect on behaviour, and moving it would change the tree that was built and tested end to end.
- Cross-family comparison: kept, for the reason the critic gives (no second copy of the loop header).
- Unconnected-QubesDB sub-test asserts only that nothing is raised: kept as is. Not raising is the behaviour (a shutdown handler that raises skips the handlers after it, plan-evidence E7), and mutant M6 (no `is not None` check) fails this sub-test with `AttributeError`.

## anthropic/claude-fable-5-2 (served by claude-opus-5-5)

- Name: fixed, as above.
- Docstring leaves out the two special cases: partly taken. The docstring now says that QubesDB errors are only logged and why. The shared-address case is documented where it is decided, in the `attached=False` branch of `reload_firewall_for_vm()` ("another running qube has this address, keep its rules").
- Line break, three W7 points: fixed in the new message.
- Replay comment covers only one kind of deferral: fixed by the new condition and comment (above).
- Size above 30 changed non-test lines (qubes-code-quality C3.1): the reason, recorded here and in SUMMARY.md. The fix has 41 added and 5 removed non-test lines, 14 of them docstring or comment lines. Each of the three ways a qube leaves its netvm (shutdown, change while paused, change after a detach) needs one call; the error policy is one method instead of three `try` blocks; the shared-address case is one condition in the existing loop; and the `attached` branch reuses the existing rm/write/signal sequence instead of a second writer. No smaller change closes the four measured cases.
- Narrow the `try` to the `reload_firewall_for_vm()` call: rejected for this tree. `untrusted_qdb` can't raise `qubesdb.Error` (it returns `None`, `qubesvm.py` L1208-1212), so both shapes behave the same; the tested tree is kept.
