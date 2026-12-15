# QubesOS/qubes-core-admin#1018: facts for the text

Written by Claude Fable 5.2 on 2026-12-14T15:52:53Z from the PR head, the branch, the published proof and the checks in
`logs/`. Each line is one fact; the prose step decides what is visible.

## The D1 list

1. Symptom: in the developer documentation built from `release4.3`, the entry for `QubesVM.get_power_state()`
   has lost its table of return values. The page shows four of the nine states (`'Halting'`, `'Dying'`,
   `'Crashed'`, `'NA'`) as running text, and the lifecycle graph and the "See also" box below it are gone.
   Sphinx reports "Unexpected indentation" and "Malformed table. No bottom table border found." for that
   docstring.
2. Who and when: anyone reading or building the API documentation of the 4.3 branch, since the cherry-pick of
   11 Dec 2026 (in v4.3.54 and v4.3.55). Nothing changes at run time. `main` isn't affected.
3. Cause: the `release4.3` cherry-pick a1bc31ab of "Adjust for pylint 4.2" (5bf99a91 on `main`, our #1008)
   removed nine docstring lines in `qubes/vm/qubesvm.py`: the table header and the rows `'Halted'`,
   `'Transient'`, `'Running'`, `'Paused'`, `'Suspended'`. On `main` that commit changes one other line of
   the file (`return` to `return None` in `start()`) and doesn't touch the docstring.
4. The change: puts the nine lines back. The file is byte-identical to its state before the cherry-pick
   (`git diff 16d5a733 ac008e38 -- qubes/vm/qubesvm.py` is empty). One commit, +9 -0, docs only.
5. Why this design: only if asked. The branch's own text is restored instead of `main`'s table, which has
   later wording changes and no `'Dying'` row. The PR targets `release4.3` because there is nothing on
   `main` to cherry-pick.
6. Verification:
   - Published proof (12 Dec, Sphinx 7.3.7 HTML build in a Fedora 41 container, before and after, with
     full-screen captures of both pages):
     https://github.com/faycalbaklouti/qubes-os-security-lab/blob/547647da45f4afc25d8ac27c8f9133bc495d7f14/proofs/QubesOS__qubes-core-admin__1018/README.md
   - The project's own Read the Docs build of the PR head (build 36592482, Sphinx 9.0.4 with `-W`) prints no
     message for `get_power_state`:
     https://app.readthedocs.org/projects/qubes-core-admin/builds/36592482/
   - Built again on 14 Dec on today's `release4.3` (d092db8b) with Sphinx 9.2.0, in three arms: without the PR
     the build reports the two errors and the entry has no table; with the PR merged it reports nothing for
     `get_power_state` and the entry has one table with ten rows (header and nine states) and its "See also"
     box; with the merge undone the errors are back. The module imports with the PR
     (`logs/sphinx-three-arms.txt`, `logs/verify-fable.txt` in the lane folder; not published).
   - GitLab pipeline of the head: success. `policy/qubesos/code-signing`: success.
7. Limits:
   - The Read the Docs check on the PR is red. Its only warning is
     `doc/index.rst:13: toctree contains reference to nonexisting document 'qubes-api'`: `release4.3` lists
     that page (added to the index by 684a72c4) and doesn't have `doc/qubes-api.rst`, which exists only on
     `main`. The branch has this warning without the PR too, and the PR doesn't touch it.
   - Nothing else: no code line changes.
8. References: #1008 (the commit that was cherry-picked), a1bc31ab (the cherry-pick), 16d5a733 (the file
   before it). No qubes-issues ticket.

## State of the branch

- PR head `ac008e381e6dec59fb3755924b2dbf393bcafd9c`, tree `26666fb75658a31a8c70ff140c6c430d47ffd158`, base
  `a1bc31ab`. The code doesn't change, so there is no push.
- `release4.3` is at d092db8b (4.3.55) today; the PR merges cleanly and the docstring is still broken there.
- No review and no comment by a person. Title stays "qubesvm: restore get_power_state() docstring rows [bug:low]".

## Corrections the current text needs

- The proof README, its tested paragraph and the alt text of the first screenshot say "three states" or "3 of
  9 states". The capture shows four (`'Halting'`, `'Dying'`, `'Crashed'`, `'NA'`), as the PR body's own
  sentence says. Use four, or no count.
- The captures show the test qube's name in the window title and two notifications of other tests. The body
  already says the pop-ups come from other tests; keep that half sentence if the captures stay.
- Add the model line; it is missing.

## Models (for the model line)

| Step | Model |
|---|---|
| finding | not recorded (the attribution record names no session) |
| patch | Claude Opus 5.5 wrote the commit on 12 Dec; Claude Fable 5.2 reviewed it as code author on 14 Dec and kept it unchanged |
| verification | Claude Opus 5.5 (the published docs build of 12 Dec); Claude Fable 5.2 (docutils and Read the Docs log, 14 Dec) |
| review | Claude Opus 5.5 (12 Dec, before posting); shape review of 14 Dec by GPT 6.3 Astra, Claude Opus 5.5 and Gemini 4 Carbon |
| text | to be written; the current body is by Claude Opus 5.5 |

Gemini 4 Neon answered in this lane between 15:05 and 15:33 UTC on 14 Dec after a provider error. Nothing it
wrote for this PR is kept: its facts file, push note, bundle and queue item were replaced by these.
