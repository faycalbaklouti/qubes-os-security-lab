# FACTS for the revision of QubesOS/qubes-desktop-linux-manager#363 (D1 fact list)

For the prose step, which writes the PR body again from this list and the final diff (D2.9). Placement: V visible, F fold, P proof folder, X drop. Every number below is on the proof page or in the diff.

New title: `updater: ignore infinite progress values [bug:low]` (the commit subject plus the tag; the old title said "not finite", and the revision only handles infinite values). `bug:low` as now; the maintainer placed the PR in the "Low priority" review order; the priority judge may change the tag.

## Symptom (V)

- Qubes Update stops reading the update results when a template reports an infinite progress value. On `main` the page then stays at "Update in progress..." with Next disabled (container test with a fake qubes-vm-update). With 4.3.26 the dialog still finishes, but the row of that template stays at its last value, 10%, with no result icon (live).

## Who and when (V, one clause)

- A template whose update agent reports `inf` as progress; qubes-vm-update passes the value on (it parses the qube's output with `float()`). No user has reported it. marmarek: "this does not appear to be something that hit any real user (and there is not really security impact here)". No security claim.

## Cause (V, one sentence)

- The progress handler converts the value with `int(float(info))` and skips unparsable lines only on `ValueError`; `int()` raises `OverflowError` for infinity, which ends the stderr reader.

## The change (V)

- One line: catch `OverflowError` together with `ValueError`, so the reader goes on to the next line. This revision drops the earlier version's 0-100 clamp and `math.isfinite()` check, and replaces its eight-case test with one test.

## Why this design (V, one clause if asked)

- The clause that already skips unparsable lines owns this case; the earlier clamp changed finite values, which the bug didn't need. QubesOS/qubes-core-admin-linux#250 (open) proposes limiting progress to 0-100 where qubes-vm-update produces it.

## Verification (V: one or two sentences; F: traces)

- Live on bare-metal Qubes OS 4.3.2 with the official 4.3.26 RPM, 4.3.26 plus this one-line change (a dom0 package built from `main` doesn't install on 4.3) and the official RPM again, stock qubes-vm-update 4.3.26: with the official package the GUI logged `OverflowError: cannot convert float infinity to integer` and the template's row stayed at 10%; with the change both rows got their result icon; a normal-only run looked the same with all packages. Screenshot pair: `363-official-again-mixed.png` (official package, after the patched one) and `363-patched-mixed.png`.
- Unit test `test_read_stderrs_after_infinite_progress`: one row reports 42.0 then inf, a second row reports its result; it fails on `main` with OverflowError, passes with the change, fails again reverted. CI as the repository runs it: 447 passed, 1 skipped (446 on `main`), pylint 10.00/10, mypy and black clean, screenshot job passes.
- F: the live run log with the GUI log lines, the three arms, the container check of `main` ("Update in progress...", Next disabled, row "In progress" at 10%; with the change "Update finished", Next enabled, Updated successfully), the CI summary.

## Limits (V: at most one sentence; rest P)

- V candidate: tested on 4.3.26 as a backport; on `main` the symptom (Next disabled) is shown with a container test, not live.
- P: the screenshots show another test session's window in the taskbar, and four of six an xfce "Log out user" dialog that another session's key input opened and closed (not covering the rows); the GUI ran in its own UTS namespace with the host name `dom0`, because the test host's dom0 has another host name; no real update with network access.

## References (V trailer)

- No issue (none exists); `Related to QubesOS/qubes-core-admin-linux#250` may be named in one clause.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88d8dd683b876b136d93ceadfe52861ae9a84a72/proofs/QubesOS__qubes-desktop-linux-manager__363-r2/README.md (README of `proof-for-publish/QubesOS__qubes-desktop-linux-manager__363-r2/`).
- Models line (from the records, see SUMMARY.md): `Models used: finding by <attribution record: unknown>, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by <council critics of the last rounds>, text by <prose step model>.` then `Written with AI assistance.`

## Leave out (X)

- How the bug was found, the PR's earlier code beyond the one-clause note, the council, lab and host names, the fork incidents, the 32-bit column and GLib warning observations (tracker note only).
