# Responses, round 3 (patch), QubesOS/qubes-core-admin#1025

Author: Claude Fable 5.2. Result of the round: clean, 3 valid critiques (GPT 6.3 Astra, Claude Opus 5.5,
Gemini 4 Carbon), no blocking point. Gemini 4 Neon returned an empty answer after 616 s; that review counts as
not done. Every non-blocking point is answered below. One changes the tree: `test_644` got one more assertion.
New head `0d9fbc20`, tree `5faa45102323a06f4dcb519afae1453f47b8c6f8`, on `main` `a9419362`.

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| N1 keep both narrow guards and their comments | Kept. |
| N2 keep the second lookup unguarded, the tag copy, permissions; no client or policy change | Kept. |
| N3 `test_644` would also pass if a later change stopped copying the creator tag | Accepted, fixed in the test. It now reads the new disposable into `dispvm`, as `test_640` beside it does, and asserts `"created-by-test-vm2"` is among its tags. Without the copy the handlers never run for the disposable, so the assertion keeps the test on the path it tests. Two test lines more, no code. |
| N4 `"created-by-<removed qube>"` looks like a literal tag | Accepted. The sentence now says "a created-by-* tag that names a removed qube". |
| N5 subject, order of the body, three `Fixes` lines | Kept. |
| N6 check logs without commit and tree, pylint failing on the Sphinx import, the 4.3 backport not told apart from the revision | Accepted. The host now passes the commit and the tree into the test image and the image has Sphinx. `checks-main-a9419362.log` and `checks-pr1025-0d9fbc20.log` print both hashes; black, pylint (10.00/10) and mypy exit 0 on both, 328 tests pass on `main` and 330 on the commit. FACTS.md says the live run used `qubes-core-dom0` 4.3.53 rebuilt from a backport (`f0b98799`, tree `ce77fb52`) whose two code hunks are the revision's line for line. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| N1 the round-2 answer argued the helper point partly the wrong way | Accepted. The stronger precedent is the code under change, and I checked it: marmarek added the lookup to `qubes/ext/admin.py` in `6f87f310` (2019), and fepitre wrote the same lookup inline in `qubes/ext/gui.py` in `9639ca59` (2021), with no shared helper. `qubes/ext/gui.py` and `qubes/ext/audio.py` keep parallel `attached_vms` loops the same way. The C3.2 argument is dropped: the helper would have two callers. `6dbce825` stays only as an example of the inline idiom. DECISION.md and PLAN.md say so now. |
| N2 the check logs don't show the tree; pylint exits 2 | Accepted, as GPT N6. One detail differs from the critic's reading: the run did set `PYTHONPATH` (`test-packages` and the qrexec checkout inside the image). What was missing was Sphinx in the image. With it pylint rates 10.00/10 on `main` and on the commit. |
| N3 `test_644` doesn't pin that disposables still copy the tag | Accepted, as GPT N3. |
| N4 the S11 warning on `--paranoid-mode` is a false positive | Agreed, nothing to change. The lane note keeps its sentence for that warning. |

## ai-gateway/gemini/gemini-4-carbon

No points. Verdict: ready.

## Size

`git diff --shortstat` against `main` `a9419362`: before this round 3 files, +32 -2 (tree `cc3aa2ee`); after it
3 files, +34 -2 (tree `5faa4510`). The two added lines are test lines in `test_644`; the reason is in N3. The PR
today is 6 files, +62 -3.

## Checks on the new tree

`unit-three-arms.log`: with main's code both new tests fail (`KeyError: 'removed'`, `KeyError: 'test-vm2'`); on the
commit both pass; with either guard taken out both fail again. `checks-pr1025-0d9fbc20.log`: black, pylint and
mypy exit 0, 330 passed.

The next round is the shape round on tree `5faa4510`.
