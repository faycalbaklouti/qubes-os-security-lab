# REV-999-PROOF: plan for the proof folder of QubesOS/qubes-core-admin#999

Problem: the proof folder that the reworked PR links must be written by Claude Fable 5.2 (never Gemini) and be
publishable in the tracker (faycalbaklouti/qubes-os-security-lab, `proofs/QubesOS__qubes-core-admin__999/`). A
maintainer opens it from the PR and has to see in a minute what was shown, on what, and what was not.

Fixed: every trace, log line, command, number, hash and version stays byte for byte, and file names stay. Only prose
changes: README.md, the prose and comment lines of traces.md, the prose lines of backport-equivalence.txt.

## Options for the README

A. Keep the old order (result table, "What was tested", names, must keep working, unit tests, not covered) and only
   reword. Cheap, but the reader meets commit hashes and build details before the reproduction and results, and the
   security grounds are nowhere.
B. Order by what the reader asks: grounds and result first, then reproduce, verbatim before/after lines, regression
   list, unit tests, what ran (commits, builds, package swap, versions), not covered, what was changed in the files.
C. Short README (lead and table only) with everything else moved to a second file. Fewer words on the first page, but
   the PR links one page and the caveats (package built from an earlier revision, probe on the earlier revision,
   `current-testing` not run) would sit a click further away.

Trade-offs: B is longer than C, but keeps every caveat on the linked page. A hides the grounds.

Maintainers' preference: B. Evidence: the user's rule of 14 Dec that a `sec` item states attacker, control, boundary,
precondition and what was shown in its first lines (qubes-issues#11412); PROOF-RULES step 4 (README has head, versions,
commands, a 2-4 row table, regression result, what was not covered); the newest Fable-written proof READMEs in the
tracker (`proofs/QubesOS__qubes-doc__1788-extract-only-verified-parts`) use this order with a grounds section and end
with the `Models used:` line; marmarta on desktop-linux-manager#362/#366 asks for live tests of existing behaviour, so
the "must keep working" list stays visible.

## Decisions

1. Option B.
2. Term: `net qube` everywhere (glossary term; the commit message uses it), not "firewall qube".
3. The result table has three columns (check, stock, with the commit). The stock-again run gets one sentence, because
   its cells repeated the stock column and a fourth column did not fit a phone.
4. Two verbatim excerpts in the visible text: check A, 8 s after expiry, stock and patched.
5. Corrections found while checking facts against the raw logs:
   - the 50 failing suite tests: the old text said "need loop devices and btrfs". The full output shows missing
     `mkfs.*` tools and a missing `create-snapshot` helper, and leftover directories in the second run.
   - the timer probe log is from the commit's earlier revision `8369478a` (same two non-test files).
   - `current-testing` had 4.3.54 and 4.3.55, not run live.
   - the journal of the patched run counts one `Traceback`; a new excerpt file shows it is from `qvm-appmenus`.
   - the swap command was `rpm -Uvh --oldpackage --replacepkgs`, the old text said `rpm -Uvh`.
   - what the sanitizer changed is listed completely (paths, container names, one warning text).
6. traces.md keeps its four folds and every command and log line. Comment lines and fold summaries are rewritten, and
   two notes explain the six-line excerpt of check 5 and the one traceback.

Chosen: B, with decisions 2 to 6.
