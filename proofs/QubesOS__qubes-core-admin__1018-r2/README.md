# QubesOS/qubes-core-admin#1018: docs build on release4.3

The PR changes only a docstring, so the test is the documentation build. Without the commit, Sphinx reports a
malformed table in the `get_power_state()` docstring and the entry has no table. With the commit merged, Sphinx
reports nothing for it and the entry has one table with ten rows: the header and nine states.

PR: https://github.com/QubesOS/qubes-core-admin/pull/1018. Commit: `ac008e381e6dec59fb3755924b2dbf393bcafd9c`.
Tree: `26666fb75658a31a8c70ff140c6c430d47ffd158`. Base: `release4.3`.

## What was run

On 14 Dec 2026, `release4.3` was at `d092db8b` (version 4.3.55), still without the nine lines. Three builds
ran in turn: the branch tip, the tip merged with the commit, and the tip again.

```
python3 -m sphinx -b html -q -d <doctrees> doc <html>
```

| Tree | Sphinx messages for `get_power_state` | Rendered entry |
|---|---|---|
| `release4.3` `d092db8b` | `ERROR: Unexpected indentation.`, two warnings, `ERROR: Malformed table. No bottom table border found.` | no table, no "See also" box |
| `d092db8b` merged with `ac008e38` | none | one table with 10 rows, "See also" box |
| `d092db8b` again | the same four messages as the first row | no table, no "See also" box |

The merge is clean (`git merge-tree --write-tree origin/release4.3 ac008e38` exits 0). With the commit, the
module still imports. The file at the commit is byte-identical to its state before the cherry-pick that lost
the lines (`git diff 16d5a733 ac008e38 -- qubes/vm/qubesvm.py` is empty).

docutils alone on the docstring gives the same result in the same three arms (`raw/docutils-three-arms.txt`).

## Messages that aren't from this change

All three builds print the same three other messages. Two are toctree entries for pages the 4.3 branch
doesn't have. The third says the test container has no graphviz `dot`, so no build draws the lifecycle graph.

The project's Read the Docs build of the PR head (build 36592482, Sphinx 9.0.4 with warnings treated as errors)
prints nothing for `get_power_state`. It still ends red on one warning, `doc/index.rst:13: toctree contains
reference to nonexisting document 'qubes-api'`, which `release4.3` has without the PR too
(`raw/readthedocs-build-36592482.txt`).

## Environment

A Fedora 41 container with Python 3.13.9, Sphinx 9.2.0 and docutils 0.23.1. Nothing changes at run time, so no
Qubes OS system was needed. An earlier page,
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/547647da45f4afc25d8ac27c8f9133bc495d7f14/proofs/QubesOS__qubes-core-admin__1018/README.md,
has full-screen captures of both rendered pages from 12 Dec, built with Sphinx 7.3.7 from the PR's original base
`a1bc31ab`. The broken entry in those captures shows four states as running text, not three as that page says.

## Files

- `raw/sphinx-three-arms.txt`: the three Sphinx builds, with every message of each build.
- `raw/docutils-three-arms.txt`: the git checks above and docutils on the docstring in the same three arms.
  Only its first line was changed for publication: it gave the test host's name, now "a test container".
- `raw/readthedocs-build-36592482.txt`: the Read the Docs build log of the PR head.

Written with AI assistance: an AI model ran the builds and wrote this page from their logs.
