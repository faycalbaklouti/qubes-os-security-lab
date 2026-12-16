# Round 1 (plan) responses, author anthropic/claude-opus-5-5

## Blocking

1. Overwrites that release space are refused at the cap. **Rejected, with reason.**
   The check charges one entry plus the new value without subtracting an old value,
   so it is conservative by at most `sizeof(struct qubesdb_entry) + 3071` bytes, and only
   for a qube already holding about 16 MiB in dom0. Such a qube can always free room with
   `qubesdb-rm` (removals are not limited), and the e2e run now shows that freed room is
   reused. An exact check needs either a second `qubesdb_search()` per qube write (the
   double lookup the old head was criticised for) or a new `qubesdb_write()` argument and a
   new result code on every caller (option C: more code in the store for a case no normal
   qube reaches). Smallest change wins (C3.1, C3.2).
2. Refusal must keep the protocol. **Already met; no change.** The check sits before
   `read_vchan_or_client()`, so `hdr->data_len` still holds the unread payload length and
   `discard_data_and_send_error()` reads exactly that payload, then answers
   `QDB_RESP_ERROR` and returns 1 (connection kept). The store and watches are not touched.
   Other failures keep their existing handling.
3. Tests cannot establish accounting. **Accepted, partly.** A scratch ASan/UBSan check
   (`work/scratch/size_check.c`, not committed: the repository has no unit-test target)
   covers new entry, grow and shrink overwrite, empty value, single and directory removal,
   no-op removal, refused insert, and 1,000 entries of varied size returning `size` to 0.
   The live run adds: after the cap, `qubesdb-rm` in the qube, then a new qube write
   reaches dom0's copy; dom0 writes after the cap; watch; restart of the qube's qubesdb;
   shutdown; and the size of normal qubes' databases in dom0. Exact-fit at the byte
   boundary is not tested separately (arithmetic is one comparison, read in review).
4. Priority basis. **Out of scope for this lane.** The orchestrator set `[bug:low]`;
   the judge's priority step owns the suffix. Recorded in the queue item notes that the
   critic asked for it to weigh qubes-issues#10473.

## Non-blocking

- Scope and layout: accepted, as planned.
- Evidence for 16 MiB: accepted. The proof will show measured normal sizes; #79/#80 are
  cited only for "bound the database", not for the number.
- Counter ownership: accepted, as planned.
- Logging: rejected. A refused qube write leaves dom0's copy different from the qube's;
  one line in `/var/log/qubes/qubesdb.<qube>.log` is how an admin finds out. The file logs
  every other refused request the same way ("write attempted by read-only client",
  "invalid data received from peer"), with no static flags.
- Build coverage: accepted. gcc and clang `-Wall -Werror` (daemon flags), libFuzzer build,
  `-Wextra` warning count unchanged (37/37), RPM builds fc41 dom0 and fc44 qube. Windows
  is built only by upstream CI; the change uses `size_t` and `sizeof` only.
- Title: accepted in spirit: "daemon: limit how much a qube can store in dom0".
- Wording points about the body: handed to FACTS.md; the body is written by prose_writer.

## Choice

B, as in PLAN.md. `git diff --shortstat` against base: plan stage, before 4 files +80/-11
(old head), now 3 files +20.
