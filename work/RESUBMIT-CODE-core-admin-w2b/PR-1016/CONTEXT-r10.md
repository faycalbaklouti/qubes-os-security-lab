# Context for council RCW2B-1016 round 10 (shape), QubesOS/qubes-core-admin#1016

Written by Claude Opus 5.5 on 15 Dec 2026 in a writer-gate session (Claude Fable 5.2 and 5.1 aren't
answering; the 15 Dec rule lets Opus 5.5 write while they are down).

## Why this round

Round 9 was the shape round on this same tree. Its council process ended with the lane session at 11:06 UTC
before it wrote a result. Two critics had answered (GPT 6.3 Astra and Gemini 4 Neon, both `ship`, no
blocking point), the Claude Opus 5.5 critic had returned nothing, and Gemini 4 Carbon had not finished. A
round without the tool's result doesn't count, so this round reviews the same tree again.
RESPONSES-round-9.md answers the two critiques. Nothing in the tree or the commit message changed.

## The tree

Commit 074da4904e891eb9ab31f242b1dc4789cdcc3574 on `main` 54618967, tree
8e99ab47c6b7a3ba9fb8089619dd075f93744a87, 5 files, +118 -1, 22 changed non-test lines. This is the tree that
will ship.

Who wrote it: the two scripts, the `load_tests` line, the `%files` line and the two tests are Claude Fable
5.2's (e92e5710 of 14 Dec). Claude Opus 5.5 wrote the class's skip condition with `SOURCE_DIR` (after round
7) and the commit message. The code is from the Anthropic family, and this round's critics are from other
families.

## Evidence on this exact tree

- `unit-arms-final.txt`: the two new tests pass with the commit, fail with the two scripts from `main`, pass
  again; they fail without the two `p.kill()` lines, and the `qvm-sync-clock` test fails when the read comes
  before the wait. It also shows where the tests load the scripts from and when they are skipped.
- `ci-final.txt`: CI's lint commands (black, pylint 10.00/10 with no message, mypy) on the commit, pylint on
  the two scripts (the same 7 messages on `main` and on the commit), and the full unit suite in plain clones
  of `main` 54618967 and of the commit. The same 50 test ids fail in both (storage and pool tests that need
  loop devices, LVM, btrfs or sudo, which the container lacks), and no id fails only on the branch.
- The live logs as in rounds 7 to 9 (nested Qubes OS 4.3.2 lab: three runs per set, stock, with the commit,
  stock again; bare-metal bursts of 24 calls), the plan and the decision. The live package carried the
  earlier commit e92e5710, whose two scripts are byte-identical to this tree's.

## Question

You may only remove. Answer the five shape questions for this tree: (1) the smallest change that fixes the
symptom, and whether the diff does only that; (2) the owner of the state and every place in the diff that
computes, filters or schedules the same thing, with file and line; (3) the existing helper, constant or
fixture that already does part of it, and what you searched; (4) the hunks, branches and tests to delete;
(5) changes beyond the bug. Then say whether the commit message as it stands should ship, and give the
verdict `ship` or `shrink`.
