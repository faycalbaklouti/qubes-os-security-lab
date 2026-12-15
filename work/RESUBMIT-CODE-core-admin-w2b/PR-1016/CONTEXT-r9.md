# Context for council RCW2B-1016 round 9 (shape), QubesOS/qubes-core-admin#1016

Written by Claude Opus 5.5 in a writer-gate session on 15 Dec 2026 (Claude Fable 5.2 and 5.1 weren't
answering).

## The tree

Commit 074da490 on `main` 54618967, tree 8e99ab47c6b7a3ba9fb8089619dd075f93744a87, 5 files, +118 -1, 22
changed non-test lines. This is the tree that will ship.

Who wrote it: the two scripts, the `load_tests` line, the `%files` line and the two tests are Claude Fable
5.2's (e92e5710 of 14 Dec). Claude Opus 5.5 wrote the class's skip condition with `SOURCE_DIR` (after round 7)
and the commit message. So the code is from the Anthropic family, and the critics of other families decide
this round.

## Since round 8

Round 8 was clean (GPT 6.3 Astra ready, Gemini 4 Neon ready, Claude Opus 5.5 ready after non-blocking points).
Two things changed, answered in RESPONSES-round-8.md:

1. The comment above `SOURCE_DIR`: "the scripts are next to the qubes package only in a source tree"
   (was "the scripts sit beside the tests only in a source tree").
2. In paragraph 2 of the message: "qvm-sync-clock now waits up to 20 seconds for the client to exit before it
   reads the date, because the read has no time limit." (was "qvm-sync-clock now waits with that limit before
   it reads, because the read itself has no limit.")

## Evidence

The unit arms on tree 2be08f44 (`unit-arms-r7.txt`; it differs from this tree only in the comment line), CI's
lint on it (`lint-r8.txt`), the decision and plan, and the live logs as in rounds 7 and 8. The unit arms and the
full suite also run again on this exact tree while this round runs.

## Question

You may only remove. Answer the five shape questions for this tree: (1) the smallest change that fixes the
symptom, and whether the diff does only that; (2) the owner of the state and every place in the diff that
computes, filters or schedules the same thing, with file and line; (3) the existing helper, constant or
fixture that already does part of it, and what you searched; (4) the hunks, branches and tests to delete;
(5) changes beyond the bug. Then say whether the commit message as it stands should ship, and give the verdict
`ship` or `shrink`.
