# Responses to plan round 3 (critic openai/gpt-6.3-astra, clean), by Claude Opus 5.5

- The refusal test can't tell the snapshots apart. **Claim narrowed.** The sub-test proves that a refused change preserves both net qubes' rules, and that the next successful change works. No public path fires `property-set:netvm` without a pre-set that replaces the snapshot first, so a stale snapshot can't be observed from a test. The facts claim only what the test proves.
- The deferred sub-test mocks `block_in_netvm()`. **Kept, with the reason.** During a deferred apply, a write through the helper wouldn't show in QubesDB. The old net qube (netvm2) already holds the drop-all rules, so the write would leave them unchanged. The new net qube's entries are rewritten right after by `net-domain-connect`. So the mock is the only thing that can detect a write there. The QubesDB assertion added in round 2 checks the resulting state on top of that.
- Snapshot in `NetVMMixin`, comment. **Kept.** The reset and default-net-qube paths of the combined tree are for the rebase.
- `blocked` -> `blocked_addresses`. **Taken** (fix commit 8bc20342, tree 140e6c88). `addresses = blocked_addresses or (vm.ip, vm.ip6)` keeps it on one line; the tuple is never empty.
- The combined tree. **Kept as planned**: rebase, property check after a failed detach, tests and live checks again on that tree.
- "opens no scheduling gap". **Fixed in the facts**: "the setter doesn't yield between the two events". The live arms stay apart from the fixture results, and the proof reports the skipped test and the warning.
- net qube vs netvm. **Taken in the facts and the body**: "net qube" for the qube, `netvm` for the property.
- Description lead, disclosure, fold. **Taken in FACTS.md** for prose_writer.py.
