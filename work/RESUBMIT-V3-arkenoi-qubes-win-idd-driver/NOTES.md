# Lane notes: RESUBMIT-V3-arkenoi-qubes-win-idd-driver

Model of this session: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, PI_MODEL=claude-opus-5-5; lane.conf asked for
Fable 5.2, the writer gate fell back to Opus 5.5 at 03:31Z, family.note).

- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council,
  qubes-maintainer-review 2026-12-16T03:33Z
- guide read: arkenoi/qubes-win-idd-driver has no guide (no `references/repos/qubes-win-idd-driver.md` in the code
  skill, none under STYLE-*/repos on the lab host). Read instead: the family guide `families/windows.md` (it covers
  the QubesOS QWT repositories, not this one), the repository's own `CLAUDE.md`, `.github/workflows/test.yml`,
  `tools/tests/run-offline-suites.sh`, and `git log`/`git blame` of the three touched files, 2026-12-16T03:52Z.

## Facts read before the first edit

- PR #11: open, one commit `66b6a8721fa47d87cd0ecb5e0ca4eb324a0e1b6e`, head branch
  `fix/testbed-tag-policy-and-windowshot-dom0`, base `main`; no comments, no reviews, mergeable (snapshot
  2026-12-16T03:03Z). Title `testbed: scope tag.Set policy and drop dom0 window fallback [sec:low]`.
- Upstream `main` now `8f8725a583cc19636a9bf73dbb801a624af2e2f0` (2026-12-16T03:23Z), 219 commits after the PR base
  `6fc6741511b38c9985ee9a3f18dcf1bfce5c1025`; none of them touches the three files (`git diff --stat` empty).
- Patch author by transcript: Gemini 4 Neon (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB entry: commit 66b6a872
  first appears right after `git commit` in session ses_da7909c37ffe5Dsrj3QQ4YhLsW, 3 messages, all
  gemini/gemini-4-neon). Original text: Gemini 4 Neon too. So the code is written again in this lane.
- CI on pull requests (`test.yml`): Windows job (relay selftest, install.cmd switches, PowerShell parse and 5.1
  syntax, invariants) and Linux jobs (`tools/tests/run-offline-suites.sh`, bind-dirs). No job reads the three files.
- The owner's CLAUDE.md: "No new suites" and "A selftest that fails and needs a quick fix is DELETED". So the PR
  adds no test; the proof is the end-to-end run.
- `win-idd-subject`: added on main on 12 Dec (4a6156da, ce065255), after the PR was opened.
  `mgmt/harness/quick-upgrade.sh:473` sets it on the qube it has just created and stops with "TERMINAL" when
  refused. The old diff's 10 policy allows only `+win-idd-testbed`, so on current main it breaks that script.
- qubes-gui-daemon `mkwindow()` (gui-daemon/xside.c:431 at 4d8c251) sets `_QUBES_VMNAME` on every window it
  creates for a qube; a window without the property is not a qube window.
- `local.WinFullScreen` (dom0/07) returns the whole dom0 screen to the dev qube by design (its header says so),
  behind dom0/20's notification guard. 15's own header promises the requested qube's own windows and nothing else.

## Shape notes (C3.1, C3.7, C3.8)

- Size: `style_check --kind shape` counts 50 changed non-test lines (WARN size). On the final tree, 39 of the 57
  changed lines are deletions (the `@anyvm` blocks, the title fallback and its comments). The 18 added lines are 4
  policy rules, two `echo` lines of the no-match message, and comments that state the new scope. No smaller change
  closes both bugs: each `@anyvm` rule and the fallback block has to go, and dom0/12 needs a scoped replacement.
- One place per idea, base -> head. `admin.vm.tag.Set` rules: dom0/12 1 -> 1, mgmt/10 4 -> 3. `@anyvm`: dom0/12
  3 -> 0, mgmt/10 4 -> 0. In dom0/15, window selection (`owner_of` calls) 2 -> 1, `title_of` 2 -> 1 (manifest
  only), `capture` call sites 2 -> 1. Nothing grows, and nothing is computed twice.
- Shortstat against `main`: old PR head `3 files changed, 23 insertions(+), 38 deletions(-)`; first rewrite
  `668c052e` `16 insertions(+), 38 deletions(-)`; after round 2 `86360ad2` `18 insertions(+), 39 deletions(-)` (one
  comment line, from round-2 point 4).
- Caller inventory, corrected after round 3: `quick-upgrade.sh:472` documents a manual `qvm-tags <vm> del
  win-idd-subject` for a subject that becomes a keeper; no script runs a tag removal. Remove stays for that.
- Shape round 3 (GPT 6.3 Astra): `ship` for tree `378c69163daf419565f80035d44542234a970b2f`, 0 blocking. Points 4
  (d, the owner's unchanged gate wording) and 5 (c, the no-match message claim is the same on main: tracker note).
- Review triage, round 2 (Gemini 4 Neon): blocking 1 (a): the runs were done; blocking 2 (a): commit message
  reworded; non-blocking 1-4 (a), in the commit message and the comments that own the scope; 5 (d) rejected (this
  repository's log has no issue trailers); 6 (a), this note. Round 1 (GPT 6.3 Astra): see its RESPONSES.md; nothing
  was added beyond the plan, and dom0/12's Set and Remove were narrowed further (to `created-by-<dev>` only).
- Comment-checker hooks fired on scratch copies under `work/` (copies of the repository's files, whose comments are
  the owner's) and on the security-rationale comments in the policy, which this repository writes for every rule.
  Nothing was removed for them.
- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T07:20:04Z (title hold fix, Claude Opus 5.5)
