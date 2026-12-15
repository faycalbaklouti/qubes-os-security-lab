# QubesOS/qubes-core-admin#1018: decision

Decision: **keep the code.** Decided again by Claude Fable 5.2 on 2026-12-14T15:50:54Z, from the PR, the branch and my own
checks below. (An earlier DECISION.md of 14:32 UTC was also mine; the FACTS.md, push.md, bundle and queue item
written at 15:09 UTC came from a Gemini fallback span and are replaced by the files next to this one.)

## The PR today

Head `ac008e38` on `release4.3` (base `a1bc31ab`), one commit, +9 in `qubes/vm/qubesvm.py`. No review and
no comment by a person; the only comment is the Codecov bot's. Title: "qubesvm: restore get_power_state()
docstring rows [bug:low]". No linked issue.

Symptom: the `release4.3` cherry-pick of "Adjust for pylint 4.2" (a1bc31ab, from our #1008) removed the header
and the first five rows of the return-value table in the `get_power_state()` docstring. Sphinx reports
"Unexpected indentation" and "Malformed table. No bottom table border found." there, and the API page shows the
four rows that are left as running text. v4.3.54 and v4.3.55 contain the cherry-pick. `main` is not affected.

## Maintainer-view note

1. Owner: the docstring of `QubesVM.get_power_state()`. Places this patch changes: that docstring.
2. Existing helper: none needed. The nine lines are the ones a1bc31ab removed.
3. Siblings: on `main` the same commit (5bf99a91) changes one line in this file, `return` to `return None` in
   `start()`, and leaves the docstring alone. `main`'s table is intact; it has later wording changes and no
   `'Dying'` row, so it isn't the text to copy.
4. Places this patch changes: one hunk.

## Why it stays

- It is the patch I would write, line for line: the cherry-pick's only change to this file was removing nine
  lines (`git diff --numstat a1bc31ab^ a1bc31ab -- qubes/vm/qubesvm.py`: 0 added, 9 removed), and the PR puts
  the same nine lines back (`git diff 16d5a733 pr/1018 -- qubes/vm/qubesvm.py` is empty). There is nothing
  smaller and nothing to choose.
- It targets `release4.3` because only that branch is broken; nothing exists on `main` to cherry-pick.
- `release4.3` moved from a1bc31ab to d092db8b (4.3.55) since the PR was opened. The docstring is still broken
  at the tip and the PR merges cleanly (`git merge-tree --write-tree origin/release4.3 pr/1018` exits 0).
- The commit message is 48 characters in the subject and six body lines that say what was lost and where the
  lines come from. A push that only rewords it would replace a signed, CI-tested commit for nothing.

## Checks of 2026-12-14

Sphinx 9.2.0 HTML build of `doc/` (logs/sphinx-three-arms.txt), and docutils on the docstring alone
(logs/verify-fable.txt):

| Tree | Sphinx messages for `get_power_state` | Rendered entry |
|---|---|---|
| `release4.3` d092db8b | "Unexpected indentation", "Malformed table. No bottom table border found.", two warnings | no table, no "See also" box |
| d092db8b merged with the PR | none | one table, 10 rows (header and nine states), "See also" box |
| merge undone | as in the first row | as in the first row |

The module imports with the PR merged.

The project's own Read the Docs build of the PR head (build 36592482, Sphinx 9.0.4, `-W`) prints no message for
`get_power_state`. It still ends red on one warning that `release4.3` has without the PR:
`doc/index.rst:13: toctree contains reference to nonexisting document 'qubes-api'` (the page exists only on
`main`). The GitLab pipeline of the head passed. Saved in logs/rtd-build-36592482-sphinx.txt.

## Mechanical checks

- `style-check --kind commit-msg`: 0 failures, 1 warning (`qubesvm:` isn't among the repository's most used
  prefixes). Answer: maintainers use this prefix in this repository (b63d487e, 58bcec2a and ba210c41 by Marek
  Marczykowski-Górecki, 5fd341b4 by Frédéric Pierret), so it stays.
- `style-check --kind shape --base a1bc31ab`: 0 failures, 1 warning (`same-stmt`: the table border line is
  written three times). Answer: a reST simple table needs its border line three times; two of them are restored
  here and the third was already there.
- Tree: `26666fb75658a31a8c70ff140c6c430d47ffd158`.

## Shape round

RCW2B-1018 round 1 (`--kind shape`, on the PR's patch, tree 26666fb7): RESULT clean. GPT 6.3 Astra, Claude
Opus 5.5 and Gemini 4 Carbon each said "ship" with no blocking point; Gemini 4 Neon returned nothing and counts
as not done. The code was written by Claude Opus 5.5 (12 Dec), so the OpenAI and Google answers are the review
from another model family. My answers are in the round's RESPONSES.md. The tree hasn't changed since.

## Must keep working

Docs only. The module still imports (checked above) and no code line changes.

## For the text (prose step)

- Say that `main` isn't affected and that this repairs the cherry-pick of our own #1008, so a maintainer sees
  why the PR targets `release4.3` directly (Opus 5.5's note in the shape round).
- The red Read the Docs check is the missing `qubes-api` page on `release4.3`, not this change.
