# Context for council RCW2B-1016 round 8 (patch), QubesOS/qubes-core-admin#1016

Written by Claude Opus 5.5 in a writer-gate session on 15 Dec 2026 (Claude Fable 5.2 and 5.1 weren't
answering). `CONTEXT-r7.md` has the background of rounds 4 to 7; this file says what changed after round 7.

## What is judged

Commit 0348828e on `main` 54618967, tree 2be08f44 (5 files, +118 -1, 22 changed non-test lines). The two
scripts, the `load_tests` line and the `%files` line are Claude Fable 5.2's code of 14 Dec and haven't changed.
Two things changed after round 7, both written by Claude Opus 5.5:

1. The test module (round 7, GPT 6.3 Astra, blocking). The class used `@qubes.tests.skipUnlessGit`, which asks
   git about the working directory, while `load_script()` loaded the scripts relative to the test module. An
   installed copy run from inside an unrelated git checkout therefore ran the tests and failed with
   `FileNotFoundError` (`unit-arms.txt`, last section). Now one module constant, `SOURCE_DIR` (the module's
   `../..`), serves both: the class is skipped unless `qubes-rpc/qubes.GetDate` is a file there ("outside the
   source tree"), and `load_script()` loads from it. No other test line changed.
2. The commit message, paragraph 2 (round 7, Claude Opus 5.5, optional points): "Kill qrexec-client after 20
   seconds, which leaves room for its own 10-second connection timeout. qvm-sync-clock now waits with that
   limit before it reads, because the read itself has no limit. On a timeout it exits without setting the
   clock." Round 7's version was "Give up after 20 seconds, which leaves room for the 10-second connection
   timeout of qrexec-client. qvm-sync-clock now waits before it reads, because the read has no time limit. On
   a timeout it exits without setting the clock."

## Evidence for the changes

- `unit-arms-r7.txt`, on 0348828e's tree in a plain clone: the tests pass with the commit, fail with the two
  scripts from `main` ("SystemExit not raised"), pass again; mutation 1 (no `p.kill()`) fails both, mutation 2
  (read before wait) fails the `qvm-sync-clock` test. In a worktree whose git directory the container can't
  see, the tests now run. Started from inside another git checkout, the clone's tests run and load the clone's
  own scripts. A copy of only the `qubes/` package directory, as the installed package has it, skips both
  tests when started from `/` and from inside a git checkout.
- `lint-r8.txt`: CI's black, pylint and mypy on the tree.
- The live runs (`live-*`, `bm-*`) used a package whose two scripts are byte-identical to this commit's; its
  test module was the earlier version with `skipUnlessGit`. In dom0 both versions are skipped, because the
  scripts don't sit beside the installed tests.

## Question

Is the changed skip condition correct and the smallest way to answer round 7's blocking point, is every
sentence of the commit message true for this code and the runs, and is anything else in the patch blocking?
