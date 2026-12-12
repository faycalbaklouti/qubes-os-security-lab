# QubesOS/qubes-core-admin#1018: docs build test

PR: https://github.com/QubesOS/qubes-core-admin/pull/1018 ("qubesvm: restore get_power_state() docstring rows"),
head `ac008e381e6dec59fb3755924b2dbf393bcafd9c`, base `release4.3` (`a1bc31ab89204764f3124dc09e092e6e95d0c1dc`).

The PR changes only a docstring. Its real environment is the Sphinx documentation build (what Read the Docs and
`make -C doc` run), not dom0. Evidence tier: real docs build, viewed in a browser on a real Qubes display.

## What was run

Both trees were built with the same command in a Fedora 41 container (Sphinx 7.3.7, graphviz 12.1.0, the
qubes-core-dom0 build dependencies, qrexec's Python package from `qubes-core-qrexec` release4.3 on `PYTHONPATH`):

```
sphinx-build -b html -q doc doc/_build/html
```

| | release4.3 `a1bc31ab` | PR head `ac008e38` |
|---|---|---|
| Sphinx messages for `get_power_state` | `ERROR: Unexpected indentation`, 2 x `WARNING`, `ERROR: Malformed table. No bottom table border found.` | none |
| Rendered `QubesVM.get_power_state()` | 3 of 9 states as run-on text, no table, no lifecycle graph, no "See also" | 9-row table, lifecycle graph, "See also" box |

Both builds also print the same two pre-existing warnings (`toctree contains reference to nonexisting document
'qubes-api'` / `'autoxml'`), unrelated to this PR.

Screenshots: `screenshots/release4.3-a1bc31ab-fullscreen.png` and `screenshots/pr1018-ac008e38-fullscreen.png` are
full-screen captures of a Qubes OS 4.3.2 dom0 display, with the built `qubes-vm/qubesvm.html` of each tree opened in
Firefox (kiosk mode) in a qube at the `get_power_state` anchor.

## Not covered

The Read the Docs build of this PR is the CI check `docs/readthedocs.org`; the local build used Fedora's Sphinx 7.3.7.

Files: `raw/release4.3-a1bc31ab-sphinx.log`, `raw/pr1018-ac008e38-sphinx.log`, `traces.md`, `screenshots/`.
