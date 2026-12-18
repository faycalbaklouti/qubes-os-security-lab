# QubesOS/qubes-core-admin#1018: the get_power_state() docstring renders as a table again (docs build)

The table of qube power states was missing on the 4.3 branch. Sphinx reported a malformed table, and the page showed 3 of the 9 states as run-on text. With the PR head, Sphinx reported nothing for the entry, and it showed the 9-row table, the lifecycle graph and its "See also" box. The PR changes only a docstring, so the test is the Sphinx build that Read the Docs and `make -C doc` run. Both builds are in [raw/](raw/), and the screenshots below show each page on a real Qubes OS 4.3.2 display.

The pull request is still open on 18 Dec 2026, with the same commit. Its description now links [a later record of that commit](../QubesOS__qubes-core-admin__1018-r2/README.md), which built the 4.3 branch of 14 Dec with and without it.

## Result

The entry is `QubesVM.get_power_state()`.

| | release4.3 a1bc31ab | PR head ac008e38 |
|---|---|---|
| Sphinx messages for the entry | `ERROR: Unexpected indentation`, 2 x `WARNING`, `ERROR: Malformed table. No bottom table border found.` | none |
| The rendered entry | 3 of 9 states as run-on text, no table, no lifecycle graph, no "See also" | 9-row table, lifecycle graph, "See also" box |

Both builds print two pre-existing, unrelated warnings: `toctree contains reference to nonexisting document 'qubes-api'` and the same for `'autoxml'`.

Each full-screen capture of the Qubes OS 4.3.2 dom0 display shows one build of `qubes-vm/qubesvm.html` at `get_power_state` in Firefox kiosk mode in a qube.

![The release4.3 build: the entry lists only three states, as run-on text, with no table and no graph](screenshots/release4.3-a1bc31ab-fullscreen.png)

`release4.3` at `a1bc31ab`: three states as run-on text.

![The build with the PR: the entry has a table of nine return values and the lifecycle graph below it](screenshots/pr1018-ac008e38-fullscreen.png)

PR head `ac008e38`: the table of nine states and the lifecycle graph.

## What was tested

The PR head is `ac008e381e6dec59fb3755924b2dbf393bcafd9c`, tested on 12 Dec 2026. Its base is `release4.3` at `a1bc31ab89204764f3124dc09e092e6e95d0c1dc`. Both trees were built with the same command in a Fedora 41 container, with Sphinx 7.3.7, graphviz 12.1.0 and the build dependencies of qubes-core-dom0. The Python package of qrexec, from the release4.3 branch of qubes-core-qrexec, was on `PYTHONPATH`.

```sh
sphinx-build -b html -q doc doc/_build/html
```

## Not covered

The Read the Docs build of this PR is its CI check `docs/readthedocs.org`. The local build used the Sphinx 7.3.7 of Fedora.

## Files

- [raw/release4.3-a1bc31ab-sphinx.log](raw/release4.3-a1bc31ab-sphinx.log) and [raw/pr1018-ac008e38-sphinx.log](raw/pr1018-ac008e38-sphinx.log): the output of both builds.
- [raw/display-run.log](raw/display-run.log): the run that opened both pages on the display, with the hash of each page.
- [screenshots/](screenshots/): the two captures above.
- [traces/](traces/), [traces.md](traces.md) and [tested-paragraph.md](tested-paragraph.md): the traces and test summary for the PR.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
