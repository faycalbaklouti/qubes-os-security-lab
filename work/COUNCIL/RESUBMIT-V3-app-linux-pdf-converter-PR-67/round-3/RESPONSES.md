# RESPONSES, round 3 (shape), RESUBMIT-V3-app-linux-pdf-converter-PR-67

Author: Claude Opus 5.5 (this lane). Critic: GPT 6.3 Astra. Tree reviewed: 4fe8cdf6356a6ac0ceeb9794bc265fa761d67c4b. Verdict: shrink.
`git diff --shortstat origin/main`: 2 files changed, 16 insertions(+), 1 deletion(-), unchanged in this round (no edit made).

## BLOCKING

1. `shutil.move()` changes behaviour beyond EXDEV (read-only archive directory with an existing same-name file; existing directory named like the PDF). **Not applied; held for the orchestrator (round 3 is the last round).**
   - Reproduced both, as `nobody` on one filesystem, calling `Job._archive()` from the base and head trees. Read-only archive directory holding a writable `test.pdf`: base raises `PermissionError`, source kept, archive keeps `old`; head succeeds, source removed, archive holds `new`. Existing directory `arch/doc.pdf`: `Path.rename` raises `IsADirectoryError`; `shutil.move` gives `arch/doc.pdf/doc.pdf` (round 1).
   - Why I still prefer the one-line `shutil.move()`: in both cases the result is the original archived, never lost. The read-only case ends exactly as main already ends in a writable archive, where a same-name entry is overwritten (proof case R4 on main: "1/1 (overwrites)"). The trusted output in the same `Job._start()` (client.py:730-735) already moves with `shutil.move()` and so has the same semantics. Both setups need the user to have made a same-name directory, or a read-only archive directory, inside `~/QubesUntrustedPDFs`; nobody reported either.
   - The requested change is not a removal. It is new code (option B of the plan: `try: rename() except OSError as e: if e.errno != errno.EXDEV: raise`, then copy and unlink, roughly 6 to 8 lines plus a test for the kept error), which round 1 already weighed and which the repository's preference for the plain stdlib construct argues against (guide section 2: marmarek on #35 and #47, "no one-call wrappers" on #44). Under the council rules a block in round 3 stops the PR, so I made no edit and hold tree 4fe8cdf with this disagreement for the orchestrator.
   - Decision needed: (A) ship 4fe8cdf as is (one-line `shutil.move()`, which I recommend); or (B) ask this lane for an EXDEV-only fallback, which needs a new patch, a new live RPM run and a new shape round.

## NON-BLOCKING

2. The smallest fix that also keeps other rename behaviour would be EXDEV-only. **Same disagreement as point 1.**
3. No helper or fixture to remove; `tests/integ.py:373-388` already checks the archived original. **Agreed.** No change.
4. Keep the test and its `errno` import. **Agreed.**
5. The mechanical shape check doesn't cover these semantics. **Agreed.** Recorded here and in SUMMARY.md.
