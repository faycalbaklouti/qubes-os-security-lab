# PLAN: revision of QubesOS/openqa-tests-qubesos#71 after marmarek's review

## Problem

marmarek (CHANGES_REQUESTED, r5009616924 on `tests/check_packages_versions.pm:46`):
"This (in the current shape) will fail on archlinux-only tests (it has yet another
format). But more generally, it will fail on tests not reporting known formats (there
may be for example windows-only runs that don't report versions at all). Better change
it to record_info and exit early (green)."

The check job must go red only on a real version mismatch. When the parent's list gives
nothing to compare, it should leave a note and pass.

## Asked for / not asked for (C6.3)

Asked for: when no component can be compared across qubes, `record_info` and return
(green) instead of `die`. This covers jobs that report no known format.
Not asked for: parsing the Arch `pacman -Q` format, any change to `fetch_packages_list.pm`
(marmarek's file), the mapping or main.pm.

## Where today's code still fails a run that reports no known format

1. Line 46, `die "no component found in more than one qube"`: Arch-only lists (pacman
   lines match neither format), Dom0-only lists. This is the line marmarek marked.
2. Line 27, `die ... if /^(\S+): (failed)?$/`: the `?` makes an *empty* listing of one
   qube fatal. `save_and_upload_log` uses `script_run`, which ignores the exit status, so
   a template where `rpm -qa; dpkg -l; pacman -Q` print nothing (for example a Windows
   template) uploads an empty file and appears as `name: `. That is a qube not reporting
   a known format.
3. `path('sut_packages.txt')->slurp` dies when the file is missing:
   `fetch_packages_list.pm` returns quietly on no parent or a 404, which is what a parent
   that never ran `upload_packages_versions` gives ("runs that don't report versions at
   all").
4. `failed` lines: written only when the upload of a listing failed under `failok`. That
   is the parent reporting a broken listing, not an unknown format.

## Options

A. Change only line 46 to `record_info` + `return`. Smallest diff, but cases 2 and 3
   still fail exactly the runs marmarek described, so he would hit the same red job.
B. Line 46 becomes the one early exit: `record_info('skip', ...)` + `return`; an empty
   listing (case 2) is no longer fatal (regex `failed$`), so it falls through to `next`
   like other unknown lines; a missing file (case 3) is read as an empty list, so it
   reaches the same exit. `failed` (case 4) still fails. About 5 changed lines, one exit
   point for "nothing to compare".
C. As B, but a `failed` listing also gives a note and passes.

## Trade-offs

A follows the line literally but leaves his scenario failing. C hides a broken parent
listing; the check would then compare fewer qubes without anyone noticing. B does what he
asked for every case he named and keeps the one failure he didn't mention.

## Maintainers' preference (evidence)

- The comment itself: "more generally ... tests not reporting known formats ... exit
  early (green)".
- Repository idiom for a skipped check: `tests/whonixcheck.pm:28-29`
  `record_info('skip', "...")` then `return;`.
- Review fixes are squashed into the commit and force-pushed (C5.2, gui-agent-linux#259);
  the repository has no unit tests (guide section 3), so no test commit; the scratch Perl
  harness stays in the proof folder.

## Choice

B. Amend the single commit (code, README line, commit message body), force-push once.
The reply says what changed in one or two sentences and that a `failed` listing still
fails, so he can say otherwise.
