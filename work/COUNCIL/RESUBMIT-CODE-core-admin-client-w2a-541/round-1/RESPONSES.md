# Round 1 (plan, incomplete): answers

Critiques: GPT 6.3 Astra (VERDICT: ready after the non-blocking changes), Gemini 4 Neon (VERDICT: blocks submission). The third critic (Claude Fable 5.2) never finished (STOPPED.md). Answers by Claude Opus 5.5, the author.

## Gemini 4 Neon

- BLOCKING 1, the fill as an `elif` after the rename branch: rejected. A renamed object can't occur: `name` is `write_once=True` in qubesd (qubes-core-admin qubes/vm/__init__.py lines 260-266, since 9f88fa7f in 2017), so `name != vm.name` is never true with today's qubesd. Restructuring the loop with `continue` or `else` would change existing lines beyond the bug (C3.3). The pylint part: the suppression is a standalone `# pylint: disable=protected-access` line before the loop, the form `_invalidate_cache_all()` uses in the same file; every new line is under 80 columns, and CI's pylint job runs on the commit in the patch round.
- BLOCKING 2, no must-keep-working list and no CI steps: accepted. PLAN.md now has the list (C1.5) and the CI commands (pylint, `python3 -m build`, `xvfb-run ./run-tests` with ENABLE_SLOW_TESTS=1, in the CI image with GitLab's digest) on main and on the commit. With the cache off, `refresh_cache()` deletes `state` from the reply two statements before the loop, so the new branch assigns None to None; I add no test for that guard (C4.3), and test_011 stays as it is.
- Non-blocking, `app:` prefix: accepted; subject "Fill empty power state caches from admin.vm.List".
- Non-blocking, a why-comment: accepted; two comment lines say that this is what get_blind() does for new objects and that a cached state, kept by events, may be newer than the reply.
- Non-blocking, a fill test with two replies: accepted; test_013 now gets two `admin.vm.List` replies with swapped states and checks the second reply's states on the same objects, with no `admin.vm.CurrentState` expected.
- Non-blocking, KSM, package repositories, C3.7 count, cross-family shape review: accepted; the proof records KSM off in dom0 and where each package came from, PLAN.md has the count (1 loop on main, 2 on the posted head, 1 now), and council.py picks the non-Anthropic critics first for the shape round.

## GPT 6.3 Astra

- Reconnect test with identical states: accepted (as above); test_015 is dropped (qubesd always sends `state=`, qubes/api/admin.py `vm_list()` lines 159-164).
- One comment line on why a populated cache wins: accepted in two short lines (above).
- "The same behaviour" and the rename exception: accepted; the plan says the fill covers objects whose name and class are unchanged, and that a rename can't occur.
- The problem sentence: accepted; it now says what the tools do in plain words and no longer claims one call per qube for qvm-start-daemon (it reads only watched qubes).
- Process sentences: accepted; deleted.
- The regression check: accepted; both tools alive and reconnected, a throwaway qube started and stopped with qvm-start-daemon starting its qubes-guid, `qvm-ls` states, and CI's jobs on both trees; test_050 is untouched; new counts reported on their own.
- Base and commit: accepted; one commit on e0746d6, both tests in it, no tool trailer, the body says why events take precedence, no authorship notes in the message.
- CHOICE B: taken.
