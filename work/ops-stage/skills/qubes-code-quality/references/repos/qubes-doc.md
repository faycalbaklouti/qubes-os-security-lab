# qubes-doc

| | |
|---|---|
| Family | `docs` ([family guide](../families/docs.md)) |
| Languages | reStructuredText (Sphinx), Python (`conf.py`, `_ext/`) |
| Test | `python -m pip install -r requirements.txt`, then `python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . _build/html` (the Read the Docs PR build; any warning fails) |
| Lint | none beyond the Sphinx build; locally `sphinx-lint` on the changed files and `sphinx-build -b linkcheck . _build/linkcheck` when links change |
| Reuse | the existing page (add a section, link instead of copying), glossary terms through `:term:`, cross-references (`:doc:`, `:ref:`, `:option:`), images under `attachment/doc/` |
| Fixtures | none: run every step on the release the page covers and say where in the PR |

Read at `main` 43dfee9c (14 Dec 2026). PR numbers: 89 merged PRs by maintainers and regular contributors out of the 200 most recently updated; commit numbers: 266 commits from those PRs. The writing rules are in [doc-style.md](../../../qubes-description-quality/references/doc-style.md).

## 1. What it is

The Qubes OS documentation at doc.qubes-os.org: user guides, how-to pages, the developer documentation and the project-security pages. Source is reStructuredText built by Sphinx on Read the Docs. `main` is the development version, `r4.3` the current release; `r4.2` is EOL and PRs for it are closed ([#1646](https://github.com/QubesOS/qubes-doc/pull/1646)).

## 2. Code style

- Follow the documentation style guide ([style guide](https://doc.qubes-os.org/en/latest/developer/general/rst-documentation-style-guide.html)): sentence-case titles with `=` over- and underlines, then `-`, `^`, `"`; an underline at least as long as the text ([#1699](https://github.com/QubesOS/qubes-doc/pull/1699)).
- No hard-wrapped prose, 3-space indents, no tabs, no raw HTML or CSS.
- Never hyperlink doc.qubes-os.org or dev.qubes-os.org; use `:doc:` or `:ref:`, or offline builds and translations break.
- Commands go in `.. code:: console` with a prompt (`$`, `#`, `[user@dom0 ~]$`); variables are `<ALL_CAPS_WITH_UNDERSCORES>`.
- Use the glossary's terms on new text (qube, app qube, disposable, net qube), even where an older page still says AppVM or NetVM.

## 3. Tests and CI

Each push to a PR starts a Read the Docs build with `fail_on_warning: true` (`.readthedocs.yaml`) and `nitpicky = True` (`conf.py`), so a broken cross-reference fails the check. Reviewers read the preview at `https://qubes-doc--<PR>.org.readthedocs.build/en/<PR>/` and run the steps themselves ("I tested your instructions on Qubes 4.3, with a debian template", [#1631](https://github.com/QubesOS/qubes-doc/pull/1631)).

## 4. Packaging

None. Read the Docs publishes `main` and the release branches. A page that describes a code change waits until that code PR is merged, or stays a draft ([#1672](https://github.com/QubesOS/qubes-doc/pull/1672)).

## 5. Commits

- Subject: median 44 characters, p90 57; imperative and capitalized, usually Add, Update, Remove or Fix; no final period. A prefix in 12%, mostly a page name (`Secondary storage:`).
- Body in 51%. One change per commit ("Each separate change should be in a separate commit", [#1778](https://github.com/QubesOS/qubes-doc/pull/1778)).
- Mergers add their own merge commits ("Merge PR #1764 ...") and sometimes apply small fixes while merging.

## 6. PR descriptions

89 merged PRs: 34% empty; non-empty bodies have a median of 14 visible words (p75 28, p90 54). Say what the page now says and why, name the issue (`Closes QubesOS/qubes-issues#N`), and say where the steps were tested. Doc PR bodies carry no screenshots; reviewers use the preview.

## 7. What reviewers ask for

- No duplication: "we prefer not to duplicate material available elsewhere" ([#1676](https://github.com/QubesOS/qubes-doc/pull/1676)); a section in an existing page instead of a new page ([#1725](https://github.com/QubesOS/qubes-doc/pull/1725)).
- User-facing material first, accurate claims ("lets not oversell Qubes", [#1609](https://github.com/QubesOS/qubes-doc/pull/1609)), and steps that work as written.
- Terminology changes go to qubes-devel first ([#1728](https://github.com/QubesOS/qubes-doc/pull/1728)); large changes start with an issue.
- AI-generated pictures are disclosed ([#1609](https://github.com/QubesOS/qubes-doc/pull/1609)).

## 8. Avoid

- Tutorials that combine Qubes with outside software: they belong in the forum's community docs.
- A new page for what fits in an existing one; release numbers in body text; "at the time of writing".
- Sweeping mechanical edits without discussion ("The results are difficult to review", [#1714](https://github.com/QubesOS/qubes-doc/pull/1714)).

## 9. Sources

- Code: QubesOS/qubes-doc `main` 43dfee9c459220c6460312505deecd9e7cc1e681 (`.readthedocs.yaml`, `conf.py`, `CONTRIBUTING.md`).
- The edit guide: https://doc.qubes-os.org/en/latest/developer/general/how-to-edit-the-rst-documentation.html
- Threads quoted: #1609, #1631, #1646, #1672, #1676, #1699, #1714, #1725, #1728, #1778 (all `https://github.com/QubesOS/qubes-doc/pull/N`).
