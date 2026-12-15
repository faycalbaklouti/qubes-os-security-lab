# Writing a Qubes OS documentation change (qubes-doc)

Derived on 14 Dec 2026 from the project's own sources: the style guide [SG], the edit guide [ED], the glossary [GL] and the build config, all read at qubes-doc `43dfee9c`, plus 200 qubes-doc PRs (2016-2026) and the 532 comments human reviewers left on them since 2023 (`data/qubes-doc-review-comments.jsonl`). Norms come from maintainers and regular human contributors. The 19 PRs by an AI-assisted account count only for what reviewers told them. Bots and our own account are excluded. `data/` means `/srv/qubes-lab/runs/completion-20261212/STYLE-PROSE-DOCS-SEC/data/`.

## 1. Where a change goes

- Source is reStructuredText, built by Sphinx and hosted on Read the Docs (RTD). One branch per release: `main` is the development version, `r4.3` the current release, and `r4.2` is EOL [SG "Release-specific documentation"]. Open the PR against one branch and the doc maintainers handle the rest. PRs for EOL releases get closed ("4.2 is EOL and the docs are 'archived'", [#1646]).
- Core docs cover Qubes itself. Tutorials that combine Qubes with outside software belong in the forum's community docs [SG "Core vs. external documentation"], because every page has to be kept current for years.
- Don't duplicate. Link to the existing page or upstream manual ("we prefer not to duplicate material available elsewhere", [#1676]). Add a section to an existing page rather than a new page ("a new how to page is overhead here", [#1725]). Keep one FAQ [#1745].
- File an issue first for anything large [ED]. Terminology changes go to qubes-devel first ("Please send this patch to qubes-devel mailing list", [#1728]). Discuss sweeping mechanical changes before writing them ("The results are difficult to review", [#1714]).
- A doc change that depends on a code PR waits until that PR is merged, or stays a draft until then. Otherwise "it would be a discrepancy between is and will be" [#1672] [#1737] [#1766].

## 2. Page structure

- A page title is sentence case with `=` over- and underlines. Then `-`, `^`, `"` for lower levels, following the Python devguide convention [SG "Headings"]. The underline is at least as long as the text, and reviewers catch a short one ("needs an extra character", [#1699]).
- A how-to page is `user/how-to-guides/how-to-<verb>-<object>.rst`, titled "How to ...". 18 of 21 open with a short paragraph before the first section, and sections are named by task ("Creating a backup", "Copying *to* dom0").
- Put what the user must do or know first ("The user facing material should be at the head", unman, [P146]). A new or renamed page goes into the `index.rst` toctree [ED].
- Don't hard-wrap prose [SG "Line wrapping"]; reviewers point to that rule [#1636] [#1657]. Indent 3 spaces, never tabs, and never write HTML or CSS [SG].
- Write in American English. Don't put the release number in body text [SG]. Don't write "at the time of writing": each page shows its last edit date [#1631]. Name the current release instead of `4.3.0` [#1743]. Give the essential fact on the page, then link to more [#1712].

## 3. Markup the reviewers check

| Need | Write | Source |
|---|---|---|
| Link to a doc page | ``:doc:`/user/how-to-guides/how-to-update` `` (leading slash, no `.rst`) | [SG] |
| Link to a section | ``:ref:`introduction/intro:What is Qubes OS?` `` (no slash, header text) | [SG] |
| Glossary term | ``:term:`net qube` `` | [SG] [#1609] |
| Tool option on dev.qubes-os.org | ``:option:`core-admin-client:qubes-prefs --help` ``; always keep the project prefix | [SG] [#1741] |
| External link | `` `text <https://example.org/>`__ ``; no reference-style links | [SG] |
| GUI element, path, program | `:guilabel:`, `:file:`, `:program:`, `:menuselection:`, `:kbd:` | [SG] [#1749] [#1674] [#1631] |
| Literal | double backticks (` ``dnf`` `) | [#1693] [#1631] |
| Warning or note | `.. note::`, `.. warning::` directives, not `NOTE:` | [SG] [#1764] |

- Never hyperlink `doc.qubes-os.org` or `dev.qubes-os.org`. Use a cross-reference, or offline builds and translations break [SG]. Don't link to GitHub for something the docs already cover [#1737].
- Keep a reference's original title unless it doesn't fit the sentence [SG "Customizing the text content of a link"] [#1741]. Point at the exact option, not just the manpage [#1733].
- Use admonitions sparingly to avoid "alert fatigue" [SG]. Avoid two in a row [#1631], keep a warning short [#1657], and don't add one the title already says [#1676].
- Tables use `.. list-table::` [SG]. Reviewers prefer a list or prose where a table renders badly on mobile [#1589] [#1677].

## 4. Commands and examples

- Say where to open the terminal ("Open a terminal in dom0 and run:"). Show the command and its output in `.. code:: console` [SG "Writing command-line examples"].
- Every command has a prompt: `$` for a user, `#` for root, `>` on Windows. Include the qube where it helps, e.g. `[user@dom0 ~]$` or `[user@net-qube] $` [SG] [#1657]. Never put comments inside a console block, since `#` reads as a root prompt [SG].
- Variables are `<ALL_CAPS_WITH_UNDERSCORES>` ("The caps is actually reserved for vars", [#1631]). Add one of: "without the angled brackets", a real-value example, or just the exact command [SG]. Reviewers ask for `<QUBE_NAME>` where a bare name is ambiguous [#1768].
- Use `[...]` for omitted output [SG]. Continuation lines must match what the user will see [#1302].
- Reviewers run the steps: "This doesn't work for me in a Debian 11 minimal qube" [#1302], "I tested your instructions on Qubes 4.3, with a debian template" [#1631]. Run every step yourself on the target release first and say where in the PR.

## 5. Screenshots and images

- Images live only in `attachment/doc/` in qubes-doc and are included with `.. figure::` or `.. image::` plus `:alt:` [ED "How to add images"]. Never hotlink. The old qubes-attachment repo "is not used for doc anymore" [#1756].
- Keep alt text short. Leave it empty or say "described above" when the text already says it [#1656] [#1677], following the W3C image decision tree.
- A screenshot shows only what the step needs, with the same windows open throughout ("It is impossible to understand correctly the screenshots", [#1631]). One concept per image and no small dense text ("cognitive overload", [#1609]).
- AI-generated pictures must be disclosed ("Add disclaimer that AI was used to generate the pictures", [#1609]).
- Doc PR bodies don't carry screenshots (0 of 86 merged). Reviewers read the RTD preview, `https://qubes-doc--<PR>.org.readthedocs.build/en/<PR>/` [ED "Viewing your pull request on RTD"].

## 6. Terminology

Use the glossary term [GL] [SG "Correct use of terminology"]. Older pages still use legacy names (AppVM 137 times against app qube 188, NetVM 50 against net qube 45, in 194 pages), so copying nearby text isn't a safe guide. Reviewers correct it on new text.

| Write | Not | Evidence |
|---|---|---|
| qube (common noun: "three qubes") | VM, Qube, Qubes (plural) | [GL] [SG "Capitalization of qube"] [#1716] [#1609] |
| Qubes OS | QubesOS, a sentence-initial "Qubes ..." that could mean qubes | [GL] |
| app qube | AppVM, TemplateBasedVM | [GL] [#1677] |
| template | TemplateVM | [GL] |
| disposable | DisposableVM, DispVM, "unnamed disposable" | [GL] [#1674] |
| disposable template | DVM template, DisposableVM Template | [GL] [#1677] |
| named disposable, standalone, service qube | StandaloneVM, ServiceVM | [GL] |
| net qube (property `netvm` in code font) | NetVM | [GL] |
| dom0, domU (lowercase common nouns), admin qube | AdminVM, Dom0 mid-sentence | [GL] |
| interface qube | GuiVM, GUI domain | [GL] |
| management qube, internal qube, policies | | [GL] |
| App Menu; Devices Widget (as `:guilabel:`) | Applications Menu; Device Widget | [#1676] [#1749] [#1752] |
| Whonix-Gateway, "e.g. ``sys-whonix``" | | [#1657] |

A class name in code font is fine when you mean the class (``AppVM``, ``DispVM``) [#1728]. Capitalize Debian and Fedora, and don't write "qube's OS", which reads like "Qubes OS" [#1631]. Name the documentation itself "the Qubes OS documentation", not "core documentation" [#1742].

## 7. Accuracy and tone

- Don't oversell: "lets not oversell Qubes" [#1609]; "I think the original statement is too strong" [P146]. Reviewers fix overbroad claims ("This is not true", [#1765]) and wording that suggests a special case where none exists [#1716].
- Cut sentences the title or the previous sentence already says ("only the first sentence is relevant", [#1676]), but keep the short explanation a reader needs ("A little explanation can go a long way", [#1714]).
- Write for users, not developers ("The glossary and documentation is primarily user facing", [#1728]).

## 8. Build and check (what CI runs)

Each push to a PR starts an RTD build. It fails on any Sphinx warning (`fail_on_warning: true` in [`.readthedocs.yaml`][RY]; `nitpicky = True` in [`conf.py`][CF], so broken references count as warnings). Today's PR build ran these two commands on Python 3.13 [RTD]. RTD writes to `$READTHEDOCS_OUTPUT/html`; locally use `_build/html`:

```
python -m pip install --exists-action=w --no-cache-dir -r requirements.txt
python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . _build/html
```

We ran the same commands on `main` at `43dfee9c` (Sphinx 8.1.3): exit 0, `build succeeded.`, no warnings (`data/docbuild/build.log`). Reviewers quote these warnings back to the author [#1720] [#1756]. `sphinx-lint` is a local aid only: `main` itself gives 122 findings, mostly trailing whitespace (`data/docbuild/lint.log`). Run it on the files you changed, along with `sphinx-build -b linkcheck . _build/linkcheck` when links change [ED].

## 9. The PR and its commits

- Doc PR descriptions are short. Merged human PRs since 2024 (n=86): median 7.5 words, 75th percentile 21, 25 empty, 24 reference an issue. Say what changed and why in one to three sentences, name the issue (`Closes QubesOS/qubes-issues#N` links it automatically, [#1657]), and say where the steps were tested.
- One topic per PR and one change per commit ("Each separate change should be in a separate commit", [#1778]; separate PRs have "a higher chance of merging", [#1657]).
- Commit subjects are imperative and capitalized with no period. 90 of 117 are 50 characters or less, median 43; the first word is usually Add, Update, Remove or Fix [CS]. The subject must stand on its own without a link ([web#273]).
- Every PR is reviewed before merge [ED "Security"]. The named mergers since 2024 are unman (52) and maiska (35); another 100 merges show a deleted account. Maintainers sometimes add their own small fixes when merging ("I will do this when merging", [#1764]) or apply the commits by hand and close the PR ("merged: <commit>", at least 6 times). Stale or EOL PRs are closed ([#1646]).

## Sources

[SG] https://doc.qubes-os.org/en/latest/developer/general/rst-documentation-style-guide.html ·
[ED] https://doc.qubes-os.org/en/latest/developer/general/how-to-edit-the-rst-documentation.html ·
[GL] https://doc.qubes-os.org/en/latest/user/reference/glossary.html ·
[CS] https://doc.qubes-os.org/en/latest/developer/code/coding-style.html#commit-message-guidelines ·
[RY] https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/.readthedocs.yaml ·
[CF] https://github.com/QubesOS/qubes-doc/blob/43dfee9c459220c6460312505deecd9e7cc1e681/conf.py ·
[RTD] https://app.readthedocs.org/projects/qubes-doc/builds/36628611/ (PR #1786, 14 Dec 2026) ·
[#N] https://github.com/QubesOS/qubes-doc/pull/N ·
[P146] https://github.com/QubesOS/qubes-posts/pull/146 ·
[web#273] https://github.com/QubesOS/qubesos.github.io/pull/273
