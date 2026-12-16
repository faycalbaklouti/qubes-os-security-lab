# Round 2 (patch) responses, author anthropic/claude-opus-5-5

`git diff --shortstat origin/main`: before this round 3 files +20 (b98912f1), after 3 files +26 (c2578e46).
The growth is point 1 below: 6 lines, raised as blocking in rounds 1 and 2.

## Blocking

1. Overwrites that shrink or keep the size are refused at the cap. **Fixed in the owner of the
   policy (`handle_write()`), no new helper.** The cheap check stays for every write; only when it
   fails, the existing `qubesdb_search(d->db, hdr->path, 1)` credits the replaced entry and its old
   value before refusing. Normal writes keep one lookup (in `qubesdb_insert()`). The failure was
   reproduced on the first revision by the handler-level check below (rev1 FAIL at the equal-size
   replacement near the cap and at exactly the cap; its shrinking replacement still fit; the final
   tree passes). Corrected in round 3.
2. The accounting test didn't exercise admission. **Fixed in the scratch check.**
   `work/scratch/admit_check.c` (not committed: the repository has no unit-test target and CI only
   builds packages) drives `handle_vchan_data()` of a dom0-side daemon through the existing fuzz
   harness stubs, with ASan and UBSan, and checks: fill to refusal (5,418 entries of 3,000 bytes,
   size 16,774,128 of 16,777,216), reply `QDB_RESP_ERROR`, refused payload consumed, equal-size and
   shrinking replacement at the cap accepted, growth past the cap refused with the old value kept
   (made unconditional in round 3; it was skipped before), exact fit to 16,777,216 accepted, one more entry refused, replacement at exactly the cap
   accepted, and freed room reused after a removal; every request on the same stream. Output in
   `work/scratch/admit_check.out`. The installed-package run stays and is published.

## Non-blocking

- Counter and direction check: kept as reviewed.
- Logging frequency: kept per refusal, like the file's other refused-request messages; see the
  round 1 answer. A rate limit would be new machinery for a log the qube can already fill with
  malformed messages.
- 16 MiB basis: the proof gives measured normal sizes of dom0's copies; the commit keeps the number
  only.
- Wording of the commit and body: the body is written by prose_writer from FACTS.md, which uses
  "adding new keys" and says that the qube's daemon gets `QDB_RESP_ERROR`. The commit message
  already says the write is answered with `QDB_RESP_ERROR`.
- Windows: not built here; upstream CI builds it. The change uses `size_t`, `sizeof` and an
  existing function only.
