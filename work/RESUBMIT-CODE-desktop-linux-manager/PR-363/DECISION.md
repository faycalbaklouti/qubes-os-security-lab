# PR 363: rewrite (shrink)

PR: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363, head 931a8ba (one commit, base d5aefb9). Revision: one commit 50c989e9 on `main` 364dc8a, tree f97668588633a3800c426f279ca6a8b58eba5f47 (the tree of the shape round). Earlier heads of this lane: f2d8ba56 (tree 9e222910, before council round 2), 5d114996 (same tree, earlier message).

Written by Claude Opus 5.5 (lane writer; Fable 5.2 was unavailable, family.note). skills loaded: qubes-code-quality 89ff5616, qubes-submission-council c4bf7894 12:56Z; qubes-description-quality f4e23140, clear-human-communication ce0062ea 13:49Z. guide read: qubes-desktop-linux-manager 6eb3956c 12:57Z.

## Maintainer's word

marmarek, 9 Dec: "While an useful hardening (if correct), this does not appear to be something that hit any real user (and there is not really security impact here). Thus, I'm placing it under "low priority" review order". No review, no request for a change. Asked for: nothing. Not asked for: everything in this revision, which is why it is one force-push without a reply (no `reply_file`).

Under today's rules this PR would not be opened (qubes-code-quality C0.2 and C0.4, which name it): a non-security bug found by code analysis, with no user report. It is open and in the maintainer's queue, so the 14 Dec instruction applies: bring it in line with the rules. Withdrawing it is the alternative the judge can still choose; PLAN.md option C.

## Owner note (C1.2)

1. Owner: `ProgressPage.handle_err_line()` in `qui/updater/progress_page.py`, which reads each untrusted stderr line from qubes-vm-update and already skips lines that don't parse (`except ValueError: return`).
2. Existing code that does part of the job: that `except` clause. `nan` and other non-numbers raise ValueError there; only infinite values escape it, as OverflowError from `int()`.
3. Siblings: `read_stdouts()` has no number conversion; the `done` branch catches KeyError for unknown statuses.
4. Places this patch changes: that one `except` line, and one test at the end of `qui/updater/tests/test_progress_page.py`.

Duplication count (C3.7): `except ... : return` clauses in `handle_err_line()`: 2 on base, 2 on head. No new helper, no new import. Shape check: 0 failures, 1 warning (`test-copy`: the page construction in the new test is the one all seven tests of this module repeat inline; moving them to a fixture would change unrelated tests).

## What the PR head did beyond the bug, and what changes

| Head (931a8ba) | Revision (f2d8ba56) | Why |
|---|---|---|
| `import math`, `isfinite()` early return | `except (ValueError, OverflowError):` | the clause that skips unparsable lines owns this (C2.1) |
| clamps finite values to 0-100 | removed | a behaviour change the bug didn't need (C3.3); QubesOS/qubes-core-admin-linux#250 proposes range filtering at the source |
| 8-case test (nan and garbage pass on `main`, the clamp cases test the extra behaviour) | one test: `read_stderrs()` reads the result line after an infinite value | tests the user-visible symptom and fails on `main` (C4.5) |
| `Co-authored-by: sisyphus-dev-ai` trailer | none | C5.3, AGENTS.md |
| subject `qui-updater: ignore progress values that are not finite` | `updater: ignore infinite progress values` | the maintainers' prefix for this module; says what the code now does |

`git diff --shortstat` against the base: before `2 files changed, 38 insertions(+), 1 deletion(-)` (5+/1- production), after `2 files changed, 36 insertions(+), 1 deletion(-)` (1+/1- production, 35 test lines).

## Must keep working (C1.5)

Normal 0-100 progress per row and the total bar; `done` statuses and their icons; lines that aren't progress; an unpatched qubes-vm-update (stock 4.3.26 producer in the live run). CI suite on the branch: 447 passed, 1 skipped, as `main` plus the new test. Live: the normal-values template in the mixed and the normal-only runs; done on bare-metal 4.3.2 (official, patched, official again), results in FACTS.md and the proof folder.

## Found on the way, not folded in (C3.8 (c))

- On `main`, a progress value too large for the 32-bit list-store column (1e30) raises OverflowError inside the GLib idle callback (printed by PyGObject; later callbacks run, the row keeps its last value), and 250 or -3 print GLib warnings when the row is drawn. Neither stops the reader. Tracker note in SUMMARY.md; QubesOS/qubes-core-admin-linux#250 proposes taking only 0-100 at the source.
