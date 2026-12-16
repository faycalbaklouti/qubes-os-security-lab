# QubesOS/qubes-linux-utils#157: keep the code, new body

Lane RESUBMIT-V3-linux-utils-2, 16 Dec 2026, Claude Opus 5.5 (PI_MODEL=claude-opus-5-5; writer gate pick while
Fable 5.2 access is constrained).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T06:52Z
guide read: qubes-linux-utils 2026-12-16T06:52Z (references/repos/qubes-linux-utils.md), before any edit

## State read

- PR head `3f04e1ca55a1b7601b3bede7eb7d60cdc1843357` (`git ls-remote` refs/pull/157/head, 16 Dec 06:5x UTC), one
  commit on main `3272160ced6ab83cdb43549c19b9e0c049f52e13`, which is still upstream main. Tree
  `cd1730110f24dfa5f99a86127268b8d899b9b833`, `qrexec-lib/unpack.c` +1/-1.
- No review, no comment, no label (GitHub snapshot taken 2026-12-16T06:16:18Z, PR updatedAt 2026-12-13T00:52:11Z).
  Nobody asked for a change, so there is no reply file.
- Author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers, signed.

## Decision: keep

- Owner: `process_one_file_link()` in the receiver picks the name an error reports. Its refused-link branch passed
  the link's target (`untrusted_content`) to `do_exit()`; every other `do_exit()` in that function and in
  `process_one_file_reg()` passes `untrusted_name`. The sender's `wait_for_result()` (pack.c) sanitizes that name
  and prints it as the link's location. The fix passes `untrusted_name` there too. I read both functions in full.
- Re-derived in this session: on a fresh branch from main I made the same one-argument edit myself; the resulting
  tree is `cd1730110f24dfa5f99a86127268b8d899b9b833`, identical to the PR's. So the shipped code is also what this
  session wrote, and the earlier patch record (lane IF2, Claude Opus 5.5 by RESUBMIT-ATTRIB/attribution.json, whose
  transcript export ends before the commit time) doesn't limit it.
- C3.7 duplication: `do_exit(-rc, untrusted_...)` after a validator: 2 places on base, 2 on head (one argument
  changed, no new expression). No helper, no new branch. C3.1: 2 changed lines.
- Tests: none added. `make -C qrexec-lib check` builds only `validator-test` (libqubes-pure); no fixture reaches
  `unpack.c`'s error path, and a new harness for one argument would be new machinery (C3.2). The behaviour is
  proven end to end: official, fixed and reverted receiver in one qube on bare-metal Qubes OS 4.3.2 (lane
  RESUBMIT-CODE-linux-utils-w2, 15 Dec), plus the earlier nested-lab before/after with regression runs (lane IF2,
  proof QubesOS__qubes-issues__10936). The tree is unchanged, so no new end-to-end run is needed.
- Commit split: one fix commit with no tests, so nothing to split.
- Commit message: kept. style-check gave 2 WARNs on 15 Dec (prefix, W12 possessive), both minor; a new commit
  just for wording would replace a signed, unreviewed commit with the same tree.
- CI per commit (this session, work/ci-per-commit.log): imgconverter unittest 14 OK, `make -C qrexec-lib check
  NO_REBUILD_TABLE=1` with the CI coverage flags exit 0, `gptfixer/test.sh` exit 0, on main and on 3f04e1ca; clean
  `make -C qrexec-lib` (`-Werror`) exit 0 with no warnings on both.
- Kind judgement: `[bug:low]` kept. A wrong file name in an error message, no security claim; the refusal itself is
  intended. User-reported (unman, QubesOS/qubes-issues#10936), so it passes marmarek's steer on non-security work.
- The kind is `pr-keep`: code and commits unchanged, only the body is new. Title unchanged (commit subject + tag).

## Reused from earlier lanes

- Code: lane IF2 (13 Dec, Claude Opus 5.5 per attribution.json), confirmed by the in-session re-derivation above.
- Proof: lane RESUBMIT-CODE-linux-utils-w2 (15 Dec, Claude Opus 5.5 by its NOTES.md; its transcript is not on
  aws2), proof folder QubesOS__qubes-linux-utils__157-reverted-run, never published. Copied to this lane's
  proof-for-publish/QubesOS__qubes-linux-utils__157/ with its model line removed (the pipeline adds the table).
- Earlier council record: COUNCIL/RESUBMIT-CODE-linux-utils-w2-PR157 rounds 1-3 (round 3 shape: ship from GPT 6.3
  Astra, Gemini 4 Neon and Gemini 4 Carbon on tree cd173011; that round has no RESPONSES.md). This lane runs its
  own plan and shape rounds.
