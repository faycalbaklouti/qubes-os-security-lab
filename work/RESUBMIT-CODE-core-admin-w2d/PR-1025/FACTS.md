# QubesOS/qubes-core-admin#1025: facts for the text

Written by Claude Fable 5.2 on 14 Dec 2026 from the final commit, the logs in this folder and the proof folder
`proof-for-publish/QubesOS__qubes-core-admin__created-by-removed-qube/`. One fact per line; the prose step decides
what is visible, folded or left to the proof.

## The D1 list

1. Symptom: no disposable can be created from a disposable template whose creator qube no longer exists.
   `qvm-run --dispvm=<template>` and `qvm-create --class DispVM --template <template>` print "Got empty response
   from qubesd", and qubesd logs `KeyError: 'disp-backup-restore'`. `qvm-tags <qube> add created-by-<name>` fails
   the same way when no qube has that name.
2. Who and when: anyone who restores a disposable template with `qvm-backup-restore --paranoid-mode`. The
   disposable that does the restore, `disp-backup-restore`, creates the qubes and is removed afterwards, so every
   restored qube carries `created-by-disp-backup-restore`. Also anyone who removes a management qube that created
   disposable templates through the Admin API. Users reported it on 4.2 (QubesOS/qubes-issues#8618, #9963, #9256);
   it reproduces on Qubes OS 4.3.2 and on `main`.
3. Cause: when a `created-by-*` tag is added to a qube, two qubesd extensions look up the qube the tag names, to
   apply that creator's `tag-created-vm-with` and `set-created-guivm` features. A new disposable copies its
   template's tags, so the lookup also runs for the template's creator. The lookup raises `KeyError` when that
   qube is gone, and qubesd answers an unhandled exception with an empty reply.
4. The change: both handlers return when the named qube doesn't exist. Nothing changes while the creator exists.
   One commit, 3 files, +34 -2: code +10 -2 (`qubes/ext/admin.py`, `qubes/ext/gui.py`), tests +24
   (`qubes/tests/api_admin.py`).
5. Why this design (only if asked):
   - The two handlers are the only code in qubesd that reads a `created-by-*` tag, and both assume the qube exists.
   - Disposables still copy `created-by-*` from their template, so `@tag:created-by-*` policy rules match as
     before. The PR's second commit, which stopped that copy, is dropped: it changes which policy rules match and
     isn't needed for any reported failure.
   - The guard is written in both handlers, as the lookup itself already is on `main` (added to
     `qubes/ext/admin.py` in `6f87f310`, written again in `qubes/ext/gui.py` in `9639ca59`); the repository guards
     lookups of a qube by name inline and has no helper for it.
   - The second lookup in the gui handler, of the GUI qube that `set-created-guivm` names, stays unguarded: a
     missing GUI qube is a configuration error and should not be skipped silently.
6. Verification:
   - Unit, in the Admin API test fixture (`unit/three-arms.log`): with main's code both new tests fail
     (`KeyError: 'removed'`, `KeyError: 'test-vm2'`); with the commit both pass; with either guard taken out both
     fail again.
   - CI's commands on `main` `a9419362` and on the commit (`unit/checks-*.log`): `black`, `pylint` (10.00/10) and
     `mypy` exit 0 on both; the four touched test modules pass, 328 tests on `main` and 330 on the commit.
   - Live on Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53, client 4.3.36, Xen 4.19.6), on a disposable template that
     was restored with `--paranoid-mode`: the signed stock package, then 4.3.53 rebuilt with the two guards, then
     the stock package again.

     | Step | Stock 4.3.53 | Rebuilt with the change | Stock again |
     |---|---|---|---|
     | `qvm-create --class DispVM --template office-dvm named-disp` | exit 1, "Got empty response from qubesd", `KeyError: 'disp-backup-restore'` in the journal | created, with the template's tags | exit 1, same error |
     | `qvm-run --dispvm=office-dvm 'echo ok'` | exit 255, empty response | prints `ok` | exit 255 |
     | `admin.vm.CreateDisposable` on `office-dvm` | fails, empty response | disposable created; its tags include `created-by-disp-backup-restore` and `created-by-dom0` | fails |
     | `qvm-tags plain add created-by-disp-backup-restore` | exit 1, empty response | exit 0 | exit 1 |
     | A creator that exists: its `tag-created-vm-with` tag and its `set-created-guivm` GUI qube reach a qube tagged `created-by-<creator>` | yes | yes | not run |
     | Named disposable of a template whose creator exists | created, with the creator's tag and GUI qube | same | not run |
     | Ordinary tag added and removed; `qvm-run --dispvm=default-dvm 'echo ok'` | works | works | not run |

     On the rebuilt package the journal has no `KeyError` in any step.
   - Proof folder (to be published by the judge): `proofs/QubesOS__qubes-core-admin__created-by-removed-qube/`,
     `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/36a8911223cec98769b63613604ef0ef2423cc33/proofs/QubesOS__qubes-core-admin__created-by-removed-qube/README.md` in the text. Its `traces.md` has the folds for the PR body.
7. Limits:
   - 4.3 is affected. `git cherry-pick` of the commit onto `release4.3` (`d092db8b`) conflicts in
     `qubes/ext/gui.py` and `qubes/tests/api_admin.py`, because the lines around the change differ there. The
     lookup line itself is the same. The live package was built from a backport onto `v4.3.53` whose changed code
     lines are the commit's (`patches/code-on-v4.3.53.diff`).
   - Not run live: that `created-by-*` tags stay refused for callers other than dom0. An existing unit test covers
     it (`test_000_tags_permission`), and the change doesn't touch that check.
   - The live run used a nested lab (KSM on at the outer host, off in dom0). Nothing in it depends on timing or
     memory.
   - On the stock package the failing `qvm-tags ... add` leaves the tag set in qubesd's memory although the
     command exits 1 (visible in the stock log). The change makes the command succeed; it doesn't change when the
     tag is added.
8. References: QubesOS/qubes-issues#8618, #9963, #9256. The client already skips `created-by-*` tags on restore
   and clone (qubes-core-admin-client `5856be34fb`; `c619222` on its 4.3 branch, in 4.3.36), so no client change
   is needed.

## State of the branch

- Final commit `0d9fbc20c210b57359aa05e9193cc815bc16ff1b`, tree `5faa45102323a06f4dcb519afae1453f47b8c6f8`, on
  `main` `a9419362d5b9acfb72f855c8037f8d7323180505`. It replaces the PR's two commits (`bc55cf91` on `d6f47cb4`).
- Subject: "Tolerate created-by-* tags naming removed qubes". The PR title becomes that subject with the tag; the
  part ", don't copy them to disposables" goes, because that commit is dropped.
- `git diff --shortstat`: PR today 6 files, +62 -3; revision 3 files, +34 -2.
- No review and no comment by a person on the PR (one Codecov comment, 12 Dec 20:37 UTC).

## Text that the revision makes stale

- The PR body describes two commits and the dropped tag change.
- Our comment on QubesOS/qubes-issues#8618 (issuecomment-7659162081) says "The second stops disposables from
  copying the template's `created-by-*` tag."
- Our comment on QubesOS/qubes-issues#9963 (issuecomment-7659161866) says "Disposables no longer copy
  `created-by-*` from their template".
- Our comment on QubesOS/qubes-issues#9256 (issuecomment-7659162269) says "The first commit of
  QubesOS/qubes-core-admin#1025 fixes that part"; there is one commit now.

Nobody has replied to or quoted these three comments (state of 14 Dec 13:54 UTC).

## Not in this PR

The dropped change (disposables not copying `created-by-*`) is a tracker note:
`tracker-note-dispvm-created-by.md`. It is not a security finding and nobody reported it, so nothing is sent.

## Models (for the model line)

| Step | Model |
|---|---|
| finding | the users' reports; no record of which model wrote the PR's first version on 12 Dec |
| patch | Claude Fable 5.2 (code, tests and commit message of the revision) |
| verification | Claude Fable 5.2 (unit runs, CI commands, the live run) |
| review | GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon (council rounds 1 to 4; the shape round is round 4) |
| text | to be written; the body now on the PR is from the first version |

Gemini 4 Neon answered in this lane from 16:28 to 16:43 UTC on 14 Dec after a provider error. It wrote no code,
no commit message and no text for this PR, and nothing it produced is used.
