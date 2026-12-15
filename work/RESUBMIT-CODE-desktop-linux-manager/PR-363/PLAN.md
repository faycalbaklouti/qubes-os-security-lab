# PLAN: revision of QubesOS/qubes-desktop-linux-manager#363

Written by Claude Opus 5.5 (lane RESUBMIT-CODE-desktop-linux-manager), 15 Dec 2026. Revised after council round 1 (answers in COUNCIL/RCODE-dlm-363/round-1/RESPONSES.md).

## Problem

On `main`, Qubes Update leaves the page at "Update in progress..." with Next disabled when a template reports an infinite progress value. The handler that reads progress lines from qubes-vm-update converts the value with `int(float(info))` and skips unparsable lines by catching ValueError; `int()` raises OverflowError for `inf`, `-inf` or `1e999`, which ends the stderr reader, and the update task dies before it re-enables Next. On 4.3 (thread-based reader) the dialog still finishes, but that template's row stops at its last value with no result icon. qubes-vm-update prints what a qube reports (it parses the qube's output with `float()`), so a template can send it.

The PR head (931a8ba) adds `import math`, an `isfinite()` early return, a 0-100 clamp and an 8-case test. marmarek (9 Dec): "While an useful hardening (if correct), this does not appear to be something that hit any real user (and there is not really security impact here)"; the PR is in the "Low priority" review order. Nobody asked for a change. The commit carries a `Co-authored-by` trailer.

## Options

A. Keep the head, drop the trailer. It also clamps finite values to 0-100, a behaviour change beyond the bug; the test pins the clamp.

B. Catch OverflowError in the existing clause: `except (ValueError, OverflowError): return`. One production line. An infinite value is skipped like every other unparsable line (`nan` already raises ValueError there).

B2 (Neon). Skip any value outside 0-100 before converting (`if not 0 <= progress <= 100: return`, four lines). Values outside 0-100 don't stop the reader (measured below), and range checks belong where the value is produced, which QubesOS/qubes-core-admin-linux#250 proposes.

C. Withdraw. marmarek kept it in the queue; the user's instruction is to bring open submissions in line with the rules.

## Measured on `main` (CI container, scratch check, not committed)

- 250 and -3 are stored and print GLib warnings when the row is drawn (`value "250" of type 'gint' is invalid or out of range for property 'value'`). 1e30 raises OverflowError inside the GLib idle callback that writes the 32-bit column; PyGObject prints it, later callbacks still run, the row keeps its last value. Neither stops the reader. Both exist on `main` without this PR: a tracker note, not part of this fix (C3.8 (c)). QubesOS/qubes-core-admin-linux#250 (open) proposes taking only 0-100 at the source.

## Maintainers' preference (evidence)

- Nearest idiom (C2.1): the same function skips bad lines by catching exceptions (`except ValueError: return`, `except KeyError: return`). B extends that clause; B2 adds a new kind of check.
- Smallest fix: marmarta on #362, "this literally has a one-line fix"; C3.1, C3.3 (no behaviour change beyond the bug, from #230 and #13).
- Subject prefix `updater:` (Piotr Bartman-Szwarc's updater commits); a body that says why (#329).

## Verification

- Owner: `ProgressPage.handle_err_line()`. Sibling: `read_stdouts()` has no number conversion. Must keep working: normal 0-100 progress, the total progress bar, `done` statuses and their icons, non-numeric lines, an unpatched qubes-vm-update.
- Unit test in `qui/updater/tests/test_progress_page.py` with the module's fixtures: `read_stderrs()` gets an infinite value followed by the qube's result line, and the result is read. Three arms: fails on `main` (OverflowError), passes with B, fails with B reverted.
- CI as the repository runs it, on `main` and the branch: tests under Xvfb with core-admin-client and core-qrexec on PYTHONPATH, pylint with `.pylintrc`, mypy, black -l88.
- Widget-level `main` check in the container: the real ProgressPage runs `update_selected()` against a fake qubes-vm-update that prints 10, inf, 50 and the result; on `main` the task ends with OverflowError before "Update finished", with B it finishes. Labelled as a container test.
- Live on Qubes OS 4.3.2 (official 4.3.26 RPM, 4.3.26 plus the identical one-line backport, official again), stock qubes-vm-update: per build a mixed run (one template reports 10, inf, 50, 100; another normal values) and a separate normal-only run; final statuses of both templates, the GUI log, fresh full-screen screenshots checked by eye. Throwaway qubes carry role names.

## Choice

B. One commit on `main` 364dc8a, subject `updater: ignore infinite progress values`, author faycalbaklouti, no trailer, no issue line (none exists). Force-pushed once without a comment; the body is written again from the final diff by the prose step.
