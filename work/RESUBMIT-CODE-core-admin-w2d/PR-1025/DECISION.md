# QubesOS/qubes-core-admin#1025: decision

Decision: **rewrite, smaller.** One commit instead of two. The handlers stop failing when the creator is gone; the
change to which tags a disposable copies is dropped from the PR.

Written by Claude Fable 5.2 (`anthropic/claude-fable-5-2`), 14 Dec 2026.

## State read on 14 Dec 2026, 13:55-14:20 UTC (read again at 17:08 and 19:13 UTC: unchanged)

| | |
|---|---|
| PR | open, not draft, title "Tolerate created-by-* tags of removed qubes, don't copy them to disposables [bug:mid]" |
| Head / base | `bc55cf91` on `d6f47cb4`; `main` was `54618967` then and is `a9419362` now (checked again 19:26 UTC); `git merge-tree` with `main` is clean |
| Size | 2 commits, 6 files, +62 -3 (code +15 -3 in 3 files, tests +47 in 3 files) |
| Tree | `072497736831fad363061d26ea002ddf7a833a02` |
| Reviews, comments by people | none (one codecov bot comment, 12 Dec 20:37 UTC) |
| CI | pipeline success, code-signing success, maintainer-tag pending |
| Linked issues | QubesOS/qubes-issues#8618, #9963 (both assigned to us, label `pr submitted`), #9256 |

## What the problem needs

Symptom, as users reported it: a disposable template whose creator qube no longer exists can't start disposables.
The usual way to get one is `qvm-backup-restore --paranoid-mode`, which leaves `created-by-disp-backup-restore` on
every restored qube. qubesd fails with `KeyError`. Adding such a tag with `admin.vm.tag.Set` fails the same way.

Reproduced on unmodified `main` `54618967` in the repository's own Admin API test fixture
(`baseline-repro-main-54618967.log`): `admin.vm.tag.Set` with `created-by-removed` raises `KeyError: 'removed'` in
`qubes/ext/admin.py:231`, and `admin.vm.CreateDisposable` on a template whose creator was removed raises
`KeyError` through `DispVM.__init__` -> `self.tags.update(template.tags)` -> `on_tag_add`.

Maintainer-view note (C1.2, CG1):

1. Owner: `AdminExtension.on_tag_add()` (`qubes/ext/admin.py:227`) and `GUI.set_guivm_on_created_by()`
   (`qubes/ext/gui.py:210`). They are the only code in qubesd that reads a `created-by-*` tag, and both assume the
   named qube exists. `DispVM.__init__()` only copies tags; `admin.vm.tag.Set` only adds one.
2. Existing idiom: `try: ... = vm.app.domains[name]` / `except KeyError:` in `qubes/ext/utils.py:132` and
   `qubes/ext/pci.py:128`. `VMCollection` has no `get()`.
3. Siblings: the client already skips `created-by-*` when it clones (`68ed06a2`, 2017) and when it restores
   (marmarek, qubes-core-admin-client `5856be34fb`; `c619222` on its 4.3 branch, in 4.3.36), so no client change is
   needed. The second lookup in the gui handler, `vm.app.domains[created_guivm]`, stays unguarded: a creator that
   names a missing GUI qube is a configuration error, and returning there would silently give the new qube dom0's
   GUI.
4. Places this patch changes: the two handlers. Expression `vm.app.domains[tag.partition("created-by-")[2]]`:
   2 places on base, 2 on head. `except KeyError` around that lookup: 0 places on base, 2 on head. The reason
   for two: the lookup itself is written in both extensions on `main`, by marmarek in `qubes/ext/admin.py`
   (`6f87f310`, 2019) and again inline by fepitre in `qubes/ext/gui.py` (`9639ca59`, 2021). Neither module
   imports the other, `qubes/ext/utils.py` holds device helpers only, and the repository guards such lookups
   inline (`evidence-inline-guards.txt`).

## Why not keep the PR as it is

- **Commit 2 changes behaviour beyond the bug** (C3.3). It stops disposables from copying `created-by-*` from their
  template. Its own message says a `@tag:created-by-X` policy rule then no longer matches those disposables.
  Commit 1 alone fixes every reported `KeyError`; the PR body says so. Nobody on the three issues asked for the
  policy change. It becomes a tracker note (`tracker-note-dispvm-created-by.md`).
- **The title needs a comma** ("Tolerate ..., don't copy ..."), which is two changes in one PR (C1.5).
- **Tests** (CG5): `ext_gui.py` gets a new class `TC_72_CreatedBy` with its own `setUp`, and one of its two tests
  passes on `main`. The three handler tests call the handlers with `MagicMock` qubes. The user-visible behaviour
  can be tested in the existing Admin API fixture instead, with no new class.
- Both commits carry the `Co-authored-by: sisyphus-dev-ai` trailer, which goes (user, 14 Dec).

## What stays

The two `try`/`except KeyError` guards of commit 1 are what I would write: they are the smallest change at the
code that makes the wrong assumption, they use the idiom of the neighbouring extension code, and they change
nothing when the creator exists. In the revision I wrote them again, with a comment that says why the case
exists (`# the tag outlives the qube it names`). The two tests are new. The disposable test also checks that the
new disposable still carries the copied tag: without that copy the handlers would never run for the disposable,
and the test would pass without testing the guards.

## Who wrote what

The PR's two commits were opened on 12 Dec by the session that ran the backup fixes; I found no record of which
model wrote them (ACTIONS.md line 405 names no lane, and the session's directory on the lab host,
`runs/backup-fixes-20261212`, holds proofs and drafts only). The revision (code, tests, commit message) is written by Claude Fable 5.2 in this lane. Its two guards
are the same construct as the first commit's, because a `try`/`except KeyError` around one lookup can be written
only one way; everything else in the diff is new.

## Must keep working

Checked live on the stock package, on the rebuilt one and on the stock one again:

- A `created-by-*` tag that names an existing creator still applies the creator's `tag-created-vm-with` and
  `set-created-guivm` features (the live run adds the tag from dom0 to a qube that dom0 created).
- A disposable of a template whose creator exists is created as before and still carries the copied tag.
- Ordinary tags can be added and removed.
- `qvm-run --dispvm` on the default disposable template.

Covered by an existing unit test only, not exercised live: `created-by-*` stays refused for callers other than
dom0 (`test_000_tags_permission` in `qubes/tests/ext_admin.py`, which the revision doesn't touch).

## Size

`git diff --shortstat`, PR today (`d6f47cb4..bc55cf91`): 6 files, +62 -3 (code +15 -3, tests +47).
Revision (`a9419362..0d9fbc20`, tree `5faa4510`): 3 files, +34 -2 (code +10 -2, tests +24).

| Step | Commit, tree | Size |
|---|---|---|
| Written on `54618967` | `3d54b392`, `499100f9` | +32 -2 |
| Rebased onto `a9419362` (17:19 UTC), then new commit message | `24bde6cf`, `cc3aa2ee` | +32 -2, same diff |
| After council round 3: one assertion more in `test_644` (two critics asked for it) | `0d9fbc20`, `5faa4510` | +34 -2 |

The last step added two test lines and no code. Reason: the assertion keeps the test on the path it is meant to
test.

## Reviews of the revision

| Round | Kind | Critics with a valid answer | Result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | 3 blocking points, all answered; all three chose the same option |
| 2 | patch | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | 1 blocking point (shared helper), rejected with evidence |
| 3 | patch | GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Carbon (Gemini 4 Neon returned nothing) | clean; one test assertion added |
| 4 | shape, on tree `5faa4510` | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | clean; three times `ship`, nothing to remove |

Record: `COUNCIL/RESUBMIT-w2d-1025/` on the lab host. The tree did not change after round 4.

## Duplicate check

Anonymous GitHub search of 14 Dec 20:17 UTC (`duplicate-check.txt`): in qubes-core-admin and
qubes-core-admin-client, #1025 is the only pull request that mentions #8618, #9963 or #9256. This item revises
that PR; it opens nothing new.

## not_before

No person has reviewed or commented on the PR (read again 14 Dec 19:13 UTC). The last comments by other people on
the linked issues are from June 2026. `not_before` is empty: the item can go out when the judge has checked it.
