# Round 1 (plan) responses, RESUBMIT-CODE-linux-utils-w2-PR157

Result of the round: incomplete. Only openai/gpt-6.3-astra answered (244 s); both Gemini critics timed out at 900 s with
an empty answer (counted as not done, P6; the same routes timed out in most rounds of other lanes that hour). The next
rounds are run again until a second family answers.

`git diff --shortstat` against main 3272160: 1 file, +1/-1, unchanged (no new commit).

## BLOCKING (gpt-6.3-astra)

1. A patch round on the actual diff and commit message must come before the shape round. Accepted: round 2 is
   `--kind patch` on `git format-patch` of 3f04e1ca (diff and message together), then the shape round on its tree
   cd1730110f24dfa5f99a86127268b8d899b9b833.

## NON-BLOCKING

- The receiver owns the error name; keep `do_exit(-rc, untrusted_name)`: accepted (option A).
- Reject B (both names, sender change): accepted.
- Option C: keep the end-to-end check rather than a harness that can't reach this call; record before, after and
  reverted, plus a regular-file and relative-link copy, and run `make -C qrexec-lib check NO_REBUILD_TABLE=1`: accepted.
  The existing proof (QubesOS__qubes-issues__10936) has before (official 4.3.19 and stock 4.3.20 builds), after, and the
  regressions R2-R5 (move, unsafe name, relative symlink in a directory, dom0-to-qube relative in-tree symlink) and the
  unit check. The stock 4.3.20 build is the same tree as the reverted arm (release4.3 without the commit); this is said
  in FACTS.md instead of re-running the lab for an unchanged commit.
- "nothing else changes" overlooks EILSEQ: accepted, checked in the code. `qubes_pure_validate_symbolic_link_v2()`
  (qrexec-lib/unicode.c:270-300) returns -EINVAL for bad flags, -EILSEQ for a bad link name, -ENOLINK for a link at the
  top level or a target that escapes, and the target check's own -EILSEQ for a forbidden character in the target. The
  one `do_exit()` covers all of them, so every refusal of a symbolic link now names the link; for a bad link name or a
  top-level link the old message named an unrelated path. FACTS.md says: "The receiver accepts and refuses the same
  links with the same error codes; only the name in the error changes."
- Lead with the symptom; "a file that copied fine" assumes too much: accepted for FACTS.md ("The sender reports the target
  of a refused symbolic link instead of the link"). In the reported case the target is a regular file of the same copy,
  which the proof shows arrived; FACTS.md states that only for that case.
- Keep one commit, the author, no trailer, the `Fixes QubesOS/qubes-issues#10936` line: accepted; checked in round 2.

## Choice

A, unchanged commit; round 2 patch, then the shape round.
