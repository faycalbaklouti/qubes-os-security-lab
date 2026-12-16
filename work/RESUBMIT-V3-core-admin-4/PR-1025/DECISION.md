# QubesOS/qubes-core-admin#1025: decision

Decision: **reuse the earlier rework (guards only), split into the fix and a tests commit, new title** (kind `pr-revision`). Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026.

## The PR today

"Tolerate created-by-* tags of removed qubes, don't copy them to disposables [bug:mid]", head bc55cf91, two commits (+62 -3); the first by Claude Opus 5.5 (attribution.json). The second commit stops disposables from copying `created-by-*` tags, a policy-visible change nobody on the three issues asked for. No comment by a person.

## The code

The held rework of lane RESUBMIT-CODE-core-admin-w2d (0d9fbc20, tree 5faa4510, +34 -2), written by Claude Fable 5.2 (that lane's transcripts): a `try`/`except KeyError` in `AdminExtension.on_tag_add()` and `GUI.set_guivm_on_created_by()`, the only readers of the tag, and two tests in the Admin API fixture. This is what I would write.

| Commit | What |
|---|---|
| cab7d9b6 `Tolerate created-by-* tags naming removed qubes` | `qubes/ext/admin.py`, `qubes/ext/gui.py`, three `Fixes` lines |
| fefba24d `tests: add created-by-* tags that name removed qubes` | `qubes/tests/api_admin.py` (need the fix) |

Tree 5faa45102323a06f4dcb519afae1453f47b8c6f8. `git diff --shortstat`: PR head 6 files changed, 62 insertions(+), 3 deletions(-); this branch 3 files changed, 34 insertions(+), 2 deletions(-).

## Follow-up (not in this item)

Our comments on QubesOS/qubes-issues#8618, #9963 and #9256 describe the dropped second commit and need an edit in place; this lane couldn't read them (anonymous API rate limit), see SUMMARY.md.

## Kind, title, reply

`[bug:mid]` kept. New title `Tolerate created-by-* tags naming removed qubes [bug:mid]`. No reply: nobody asked.
