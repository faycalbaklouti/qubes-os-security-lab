# QubesOS/qubes-core-qrexec#262: decision

Decision: **rewrite, smaller.** Check the generated policy line with the parser's own one-line check before writing it; leave the file mode alone. Decided on 16 Dec 2026 by this lane (RESUBMIT-V3-core-qrexec-2), running on Claude Opus 5.5, after council plan round 1 (Gemini 4 Neon), patch round 2 and shape round 3 (GPT 6.3 Astra).

## State read

Open, head `b63afa9a` on `main` `af105736`, one commit, no review, no comment by a person (Codecov only). It closes QubesOS/qubes-issues#11378 (ours; `C: core`, `P: default`, `needs diagnosis`, `pr submitted`, `affects-4.3`).

## Why rewrite

- The posted patch was written by Gemini 4 Carbon (RESUBMIT-ATTRIB), which the rules no longer allow for submitted code. The 15 Dec rework ran on lanes4 (no readable transcript), so nothing of it is reused; every line here was written in this session.
- It added a second validator next to a `Rule.from_line()` call (qube-name and UUID regexes, a reserved-name list, a length limit), reformatted the untouched script, changed `FilePolicy()` to skip `/run/qubes/policy.d`, and set the file mode and group, a second change (guide section 8, #115; C1.6).

## Owner note (C1.2)

1. Owner: `main()` of `qubes-rpc-dom0/policy.RegisterArgument`, the only writer of the file; it already loads `FilePolicy()` for its duplicate check, under the lock.
2. Helper reused: `Rule.from_line()` (`qrexec/policy/parser.py`), the parser's check of one line, which applies `validate_service_and_argument()`, the source and target rules and the action checks.
3. Sibling: the duplicate check in the same block refuses with `die()`; the new refusal does the same.
4. Places changed: in `main()`, the rule line is formatted before the file is opened and checked; on `PolicySyntaxError` the script refuses and creates nothing. Two imports.

Duplication counts (C3.7), base -> head: `Rule.from_line(` in the repository 45 -> 46 (the parser's own check, reused), `except PolicySyntaxError` 3 -> 4, `POLICY_RULE.format(` 1 -> 1 (moved, not copied).

## Commits and size

- `302d478d` `Check the rule in policy.RegisterArgument before writing it`, `a3418247` `tests: check service names in policy.RegisterArgument` (a helper that loads the script with both policy directories and the log setup redirected, a valid registration, and a service name with `+` or an empty one, each refused with the parser's reason).
- Diff against `main`: posted head `2 files changed, 292 insertions(+), 38 deletions(-)`; revision `2 files changed, 75 insertions(+), 8 deletions(-)` (18 changed lines in the script). Final tree `bd0f8992652dcc99e6102e854b1d94075b1e5404`; shape round 3 said ship.

## The mode half of #11378

Left out: with `0600 user:user` the file is readable by root (the policy daemon) and the dom0 user (the policy tools), so nothing visible breaks (12 Dec live run). `Fixes` stays, since the remaining half is not a bug; the body says why the mode is left out. The issue's "root-only" wording is a tracker note.

## Checks

`main` 404 passed; fix-only commit 404 (tree 519fb70a); both commits 407 (tree bd0f8992); black and pylint clean on each; vim tests pass on bd0f8992 (rerun on 16 Dec 05:5x; the first vim run was on an earlier tree). The unit logs name the commits a3a766f9 and 53203c0c, the same trees before the commit messages were reworded.

`style-check` on the final branch: commit messages 0 FAIL 0 WARN; `--kind shape` 0 FAIL, 1 WARN (old-tests: the local `from unittest import mock` in `test_api_get_files` moved to the module imports, because the new tests use `mock` too, so the file imports it once).

The refused registration's log line reads `<file>:None: <reason>`: `PolicySyntaxError` always prints a line number, and the rule isn't in the file yet. Cosmetic; changing it would need a fourth council round, so it is a tracker note (TRACKER-NOTES.md 7). On `main` plus the tests commit (also the fix reverted from the final tree) both invalid cases fail and the valid registration passes. End to end: see FACTS.md (bare-metal Qubes OS 4.3.2, the official, `main` and fixed scripts through real qrexec calls in scratch policy directories, and the dom0 package with the change for a real registration).
