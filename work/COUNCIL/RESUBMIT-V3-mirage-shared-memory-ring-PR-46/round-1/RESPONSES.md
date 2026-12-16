# Round 1 (plan) responses, author Claude Opus 5.5

## BLOCKING

1. 32-bit mask. Accepted, fixed in the owner (`idx_mask`). `Int64.to_int 0xffff_ffffL` is -1 where int has 31 bits, so a producer behind the consumer would give a negative distance and skip the loop. The existing primitives can't carry 32 bits there anyway: `unsafe_load_uint32` returns `Val_int(uint32)`, so on a 31-bit int the shared indices are read modulo 2^31, and our counters wrap at the same point. The mask becomes `if Sys.int_size > 32 then Int64.to_int 0xffff_ffffL else max_int`: on 64-bit the distance is exact modulo 2^32; on 31-bit it stays non-negative, an honest distance (at most nr_ents) is unchanged, and any larger value is rejected, so the loop is bounded on both. Not run on a 32-bit compiler (none available to this lane); recorded as untested scope in FACTS.md, not claimed in the body.
2. Notification decision. Accepted. The change is needed for the wrap (after 2^32 requests our counter minus the peer's event is huge and push never asks for a notification, which is how the ring stalls in the wrap program), and it also changes the event-ahead case before any wrap: main asks for a notification when the peer's event index is still ahead, C's RING_PUSH_REQUESTS_AND_CHECK_NOTIFY does not. New OUnit case for Front and Back: event index 2, push 1 slot -> no notification, push a 2nd -> notification. The wrap program already fails a round when a push doesn't ask for a notification; it is re-run on the new tree.
3. Hanging tests. Accepted. The callback raises a test-local exception on any call, so on main the tests error out at the first consumed slot instead of looping; rejection must come before the first callback. Three arms (base, fix, fix reverted) recorded in the lane.
4. Same instance survives. Accepted. The rerun records the firewall's domain ID and `xl list` state before and after the injection, the innocent client's traffic after it, and the console lines for the rejected ring (mirage-net-xen logs "Failed to read the ring" and drops that ring). The base kernel is the published base build (main unchanged); its sha256 is checked against the proof page before reuse.
5. Folds and trailers. Accepted: bold "Testing and verification" fold first, then one plain fold per run with decisive lines only, then `Fixes #45` and the one-sentence disclosure.

## NON-BLOCKING

1. One distance helper and one checked count beside `slot`, one producer snapshot per batch, order of callback and counter update kept per side: accepted, that is the code.
2. C's capacity rule stays with mirage-net-xen#128; the text calls the bound a limit on one batch: accepted.
3. Capacity boundary: accepted. The valid case fills the ring exactly (nr_ents slots), the far-ahead case is nr_ents + 1. That also removes the 0xfffffff0 literal from the tests.
4.-6. Wording of the plan's problem statement and to_string note: accepted for FACTS.md (finite but huge loop over the same slots; wrong pending count after a wrap; to_string reports the corrected pending count, counters print as before).
7. Test commit subject: accepted, `test: check that Ring.Rpc rejects invalid producer indices`.
8. Norms are Qubes', not Mirage's: accepted; prose examples come from this repository first.
