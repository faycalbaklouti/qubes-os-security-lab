# qubes-issues#11371 and #11372: the new tests for disposable tags and stale preloaded disposables fail without the fixes and pass with them

The new tests check that a disposable gets the interface qube and audio qube tags of its own template. They also check that a preloaded disposable is refreshed when the firewall rules or tags of its template change. They fail on the main branch of qubes-core-admin and pass with each fix. They ran in the project's Fedora CI container, so this is not a Qubes OS run. The live observations of both issues are in [trace 09](../../traces/09-live-preloaded-disposables-keep-old-firewall.txt) and [trace 41](../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt).

The fix for [QubesOS/qubes-issues#11371](https://github.com/QubesOS/qubes-issues/issues/11371) is [QubesOS/qubes-core-admin#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014). That issue is about a disposable whose template has a non-default interface qube or audio qube: the disposable keeps the protected tags of the system default.

The fix for [QubesOS/qubes-issues#11372](https://github.com/QubesOS/qubes-issues/issues/11372) is [QubesOS/qubes-core-admin#1015](https://github.com/QubesOS/qubes-core-admin/pull/1015). That issue is about preloaded disposables that keep old firewall rules and tags after their template changes.

## Result

`main` was `e27c86b6`. The run before each fix used `main` with only the new tests, and the run after it added the fix. The test names are the ones in each pull request.

| Tests of | Before the fix | With the fix |
|---|---|---|
| #1014 | 4 failures in 2 tests | 2 tests pass |
| #1015 | 2 failures in 2 tests | 2 tests pass |

The four failures of #1014 come from its two tests, one for `guivm` and one for `audiovm`. Each failed twice: with the property set to `dom0`, and set to none.

A third run checks the tag part of #1015. With the 7-line tag comparison removed from `is_preload_outdated()`, one test fails with `{} != {'tags': ['allow-net']}`.

`black` 26.12 with `-l 80 --check` leaves the touched files unchanged: 3 files in one run and 4 in the other.

## Environment

The tests ran in the Fedora CI container of qubes-core-admin. No Qubes OS system was involved, and nothing in these tests depends on timing or memory accounting.

## Files

- [`prepost.log`](prepost.log), 1689 bytes: every run with the `unittest` runner. It also holds the extra tag check and the `black` check.
- [`prepost-01.log`](prepost-01.log), 995 bytes: the tests of #1014 with `pytest`.
- [`prepost-02.log`](prepost-02.log), 636 bytes: the tests of #1015 with `pytest`.

The files are copied unchanged from the working directory of the test run.

Models used: tests by Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
