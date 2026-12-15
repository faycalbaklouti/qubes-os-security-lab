# QubesOS/qubes-core-admin#1018: docs build test

The API documentation of the 4.3 branch has lost the table of power states of a qube, and this PR puts it back.
PR: https://github.com/QubesOS/qubes-core-admin/pull/1018 ("qubesvm: restore get_power_state() docstring rows"),
head `ac008e381e6dec59fb3755924b2dbf393bcafd9c`, base `release4.3`. The PR changes only a docstring, so its real
environment is the Sphinx documentation build that Read the Docs runs.

Result: on `release4.3` the entry for `QubesVM.get_power_state()` has no table of power states. Sphinx reports
"Unexpected indentation" and "Malformed table. No bottom table border found." for that docstring. The page shows
the four remaining states as plain text: Halting, Dying, Crashed and NA. With the PR
merged, Sphinx reports nothing for the docstring, and the entry has one table with the header and all nine states.

## What was run

I built `release4.3` at `d092db8b` (4.3.55) on 14 Dec 2026, with Sphinx 9.2.0 and docutils 0.23.1 in a Fedora 41
container. It ran three times: as it is, merged with the PR head, and with the merge undone.

| Tree | Sphinx messages for `get_power_state` | Rendered entry |
|---|---|---|
| `release4.3` `d092db8b` | 2 errors, 2 warnings | no table, no "See also" box |
| `d092db8b` merged with the PR | none | 1 table of 10 rows (header and nine states), "See also" box |
| merge undone | the same 2 errors and 2 warnings | no table, no "See also" box |

The container has no graphviz, so the lifecycle graph is drawn in none of the three builds. A check with docutils
alone on the docstring gives the same result: no table and the two errors without the PR, one table of 10 rows and
no message with it. The PR merges into `d092db8b` without a conflict, and the module imports with it.

The file at the PR head is byte-identical to the file before the cherry-pick (`16d5a733`): the cherry-pick
`a1bc31ab` removed nine lines and the PR adds the same nine lines back.

## Read the Docs

The project's own build of the PR head (build 36592482, Sphinx 9.0.4 with `-W`) prints no message for
`get_power_state`. It fails on one warning that `release4.3` has without the PR:
`doc/index.rst:13: toctree contains reference to nonexisting document 'qubes-api'`. That page exists only on `main`.
Build page: https://app.readthedocs.org/projects/qubes-core-admin/builds/36592482/

## An earlier build

On 12 Dec 2026 the PR head and `release4.3` at `a1bc31ab` were built with Sphinx 7.3.7 and graphviz 12.1.0. That
build gave the same messages for the docstring. Its logs are `raw/release4.3-a1bc31ab-sphinx.log` and
`raw/pr1018-ac008e38-sphinx.log` in this folder.

## Not covered

The PR changes no code, so nothing was run in dom0.

## Files

- `raw/sphinx-three-arms.txt`: the three Sphinx builds of 14 Dec.
- `raw/docutils-and-merge.txt`: the docutils check and the merge check.
- `raw/rtd-build-36592482-sphinx.txt`: the Sphinx output of the Read the Docs build.
- `raw/release4.3-a1bc31ab-sphinx.log` and `raw/pr1018-ac008e38-sphinx.log`: the build of 12 Dec.

Models used: patch by Claude Opus 5.5, verification by Claude Opus 5.5 and Claude Fable 5.2, text by Claude Opus 5.5.

Written with AI assistance.
