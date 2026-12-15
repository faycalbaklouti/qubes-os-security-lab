# Round 9 answers, part B (pages 12 to 23), DOCS-ADV-02-1, written 15 Dec 2026 by Claude Opus 5.5

Keys: G = GPT 6.3 Astra, N = Gemini 4 Neon, C = Gemini 4 Carbon; B = blocking. All three confirmed the round-8 fix on page 12. Sources are in `EVIDENCE-round-9.md` (round-10 inputs).

## Blocking points

- G-B1 (18, "all 17 entry frames had only zero bytes after their names"): fixed. `vmtap.py` counts the unused path bytes and the padding (`postNUL+pad_nonzero`), and the length field after them is not zero (line 30 ends in `04000000`). The sentence now names what was measured: "In all 17 entry frames of the initial sync, the unused path bytes and the padding were zero (Trace 15, lines 14 to 30)."
- G-B2 (18, Technical details, "so they carry leftover path bytes, not uninitialized stack data" claims the origin of every byte of the trailer): fixed from the code. `handle_multiread()` copies the request path, sets the type of the request header, `strncpy`s each entry name into it (which zero-fills the rest of the path), and before the trailer clears only the length and the first path byte; the header itself is the one read from the client. The text now reads: "The end-of-data trailers (`daemon/db-cmds.c:589-593, 641-645`) reuse the header of the request. The daemon sets its type, clears its length and its first path byte, and sends the rest back to the client that made the request. That rest is the tail of the last entry name, or the rest of the request path when nothing matched, plus the padding of the request." The sentence under the trace keeps the narrower claim for the one trailer Trace 15 shows ("so those 12 bytes are left over from that name, not uninitialized stack data"), which G and N accepted.
- N-B1 (22, "The attacker would have to guess its number" goes beyond "a fresh unknown MFN"): fixed with the wording of the base page and the temporal qualifier N asked for in round 7, and the judgment attributed to the verifier, whose four reasons this section lists (the base page calls it "the blind `memory_exchange` path"): "The 64-bit `SHARED_M2P_ENTRY` and `INVALID_M2P_ENTRY` values exist only on one path. On that path, `memory_exchange`, Xen allocates a fresh frame whose number the guest doesn't know yet, so the verifier judged a race on it impractical."

## Non-blocking points

- N (18, the pronoun "it" in the `qubesdb_fire_watches()` sentence has two referents): fixed: "In the Linux build, `qubesdb_fire_watches()` (`daemon/db-core.c:244-275`) fills every field of its header except the padding, and sends that header to the local watch clients of whichever daemon runs the function."
- N (18, a trailer can echo the requester's own padding and, when nothing matched, the rest of its path): fixed with G-B2.
- G, N (18, "including ASLR pointers" in the excerpt): the `#` lines are notes of the base page, not lines of Trace 15 (the trace has no line that starts with `#`). The excerpt stays byte for byte, as the brief requires, and the sentence under it now says so: "The `#` lines in this excerpt are notes of this page, not trace output. The "ASLR pointers" they mention are address-shaped values, as the next paragraph explains." The next paragraph says what Trace 15 showed: stack, canary and PIE-shaped words, no `libc` or `mmap` pointers, and no `/proc/<pid>/maps` correlation.
- N (18, "the guest VM" in Technical details, W9): fixed: "to the qube".
- C (12 and 22, round-8 fixes resolved; 18 matches the trace and the code; the structure, hold-back and folding decisions; W11 on unchanged sentences): agreed. The W11 sentences are kept as the round-5 arbiter ruled.
- G (12, 18 and 22 scope and organization): kept.

Round 10 part B confirms these changes on pages 18 and 22.
