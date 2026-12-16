# RESUBMIT-V3-linux-utils lane notes

Model of this session: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, lane.conf "anthropic/claude-opus-5-5 high").
Writer gate: Fable 5.2 constrained; this lane runs on Opus 5.5.

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council (and clear-human-communication rules via the description skill and AGENTS.md) 2026-12-16T04:42Z
guide read: qubes-linux-utils 2026-12-16T04:42Z (references/repos/qubes-linux-utils.md); first edit 04:45Z.

## C8 evidence, #156

1. guide read before the first edit (04:42 < 04:45).
2. Existing open PR (not a new submission); problem reported by users (QubesOS/qubes-issues#5866; #7546 closed as its
   duplicate). No unanswered review. Not a duplicate: our only PR for this (submissions.md line 212).
3. Base: main 3272160 (fetched 16 Dec). Old head was on caf6beb.
4. Owner note: DECISION.md "Owner". Helper reused: zlib (gptfixer, debian/control).
5. Duplication: CRC-32 implementations in the repository: 2 on base, 2 on the old head, 1 on this branch.
6. Triage: council round-*/RESPONSES.md; shortstat before (old head) 5 files +531/-9; after 7 files +41/-105.
7. Changed non-test lines 134 (style-check WARN size): 102 are the deleted table and byte loop; added non-test lines 17.
   No smaller change removes the second CRC-32.
8. CI commands on main and on every commit: PR-156/unit/per-commit-ci.log, all exit 0. clang: fails on `-pie` in a
   compile step on main as on the branch (pre-existing, CI uses gcc).
9. Arms: new test passes on main's code, passes on the head, fails with the empty-buffer guard removed
   (unit/arms-and-sanitizers.log). gcc ASan+UBSan pass.
10. Built as shipped and run: earlier rework's bare-metal proof; this branch builds the same library byte for byte
    (unit/compare.log).
11. Commit messages: style-check commit-msg 0 FAIL 0 WARN each; no trailers; author/committer noreply.
12. Shape round: see council round 3.

## Found while working (not in this PR)
- The earlier rework's proof had a log named "revision-clang-werror" that ran gcc (Makefile sets CC=gcc). Removed from
  this lane's proof copy and its traces; the README now says clang can't build qrexec-lib because of `-pie` in
  compile steps (also on main). Not a PR: build-flag nit, no user impact.

## Lab state
No VM, qube or lab started by this lane. Scratch builds only under /srv/lanes/RESUBMIT-V3-linux-utils/work on aws2.
