BLOCKING: none
NON-BLOCKING:
- Commit message paragraph 2, sentence 2 ("qvm-sync-clock now waits with that limit before it reads, because the read itself has no limit.") drops the time qualifier (W9, T7) while the diff's `p.stdout.read(36)` visibly enforces a 36-byte size limit, and it repeats the word "limit" in both clauses; paragraph 1 and the inline comment in `qvm-tools/qvm-sync-clock` both qualify it as a time limit. | Qualify the second clause in words as lacking a time limit or timeout so it stays consistent with paragraph 1 and the inline comment and does not conflict with the 36-byte read cap.
CHOICE: n/a
VERDICT: ready
