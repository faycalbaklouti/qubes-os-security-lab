# QubesOS/qubes-core-admin#1014: facts for the text

Written by Claude Fable 5.2 on 14 Dec 2026 from the final commit, the unit and CI logs and the live run of
14 Dec. Each line is one fact; the prose step decides what is visible. `<PROOF_URL>` stands for the tracker
permalink of `proofs/QubesOS__qubes-core-admin__1014/README.md` once the judge has published the folder
`proof-for-publish/QubesOS__qubes-core-admin__1014/`.

## The D1 list

1. Symptom: a disposable keeps the `guivm-*` or `audiovm-*` tag of the system default when its disposable
   template uses another GUI or audio qube, or none. Policy rules written for that tag then match it. With
   sys-gui as the default GUI qube, a disposable whose disposable template is set to dom0 still carries
   `guivm-sys-gui`, so the rules that the GUI domain setup grants sys-gui for its own qubes apply to it.
2. Who and when: systems where a disposable template's `guivm` or `audiovm` differs from the system default.
   In practice that needs a GUI domain or an audio domain (sys-gui, sys-audio), which are opt-in. A default
   installation, with everything on dom0, isn't affected. Qubes OS 4.3 has the same code: the issue shows
   the stale tag on 4.3.2 with qubes-core-dom0 4.3.53.
3. Cause: the GUI and audio extensions set these tags on `domain-init`. A new disposable copies its disposable
   template's properties afterwards with `clone_properties()`, which fires no `property-set` event, so the
   tags are never updated.
4. The change: both extensions handle `clone-properties` and call the function that already sets the tag.
   One commit, +46 -1: 18 changed lines in `qubes/ext/gui.py` and `qubes/ext/audio.py`, two tests of 29 lines.
5. Why this design (only if a maintainer would ask): `clone_properties()` already fires `clone-properties`,
   and nothing handled it. The handlers reuse the code that owns the tags, so there is no second copy of the
   tag logic. The new entry in the audio extension's event filter is needed because the qube isn't fully
   constructed at that point.
6. Verification:
   - Live, 14 Dec, Qubes OS 4.3.2 with `qubes-core-dom0` built from `main` (base d6f47cb4), three runs. Without
     the commit, disposables of a disposable template on another GUI and audio qube carried
     `audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui`; with it, `audiovm-test-gui guivm-test-gui`.
     With a qube `test-gui` as system default GUI qube and a disposable template set to dom0 or to none, the
     disposables carried `guivm-test-gui` without the commit, and `admin.vm.List` from `test-gui` to them
     was answered under a rule for `@tag:guivm-test-gui`. With the commit the tag is gone and the call is
     refused. The third run repeats the first. `<PROOF_URL>`
   - Unit: `test_120_dispvm_guivm_tags` and `test_121_dispvm_audiovm_tags` pass with the commit; all four
     subtests fail with the two source files from `main`; they pass again with the commit.
   - CI's commands on the commit: black, pylint (10.00/10, no message), mypy as on `main`; the full unit suite
     fails only in tests that also fail on `main` in the test container.
   - `release4.3`: the commit cherry-picks without a conflict; the two tests pass with it and fail without it.
7. Limits:
   - A disposable created with an explicit `guivm` that differs from its disposable template's still gets
     the template's tag as well, because all tags of the disposable template are copied afterwards. That is
     a separate path and not changed here (tracker note).
   - Windows and sound weren't exercised: `test-gui` is an ordinary qube. The GUI domain's own policy file
     wasn't installed; one line of the same form was used.
   - The live run used the PR's original base (d6f47cb4), not today's `main` (54618967, 12 commits ahead).
     The two changed files are identical on both.
8. References: `Fixes QubesOS/qubes-issues#11371` (in the commit message). No companion PR.

## State of the branch

- New commit `cd7808edd23591d342de2ca208d856d4c64628fe` on `main` 54618967, tree
  `6481b6cfc5c12111088e94703c57c7fae01bc475`. It replaces `2e89e6fd` (one commit) with one force-push.
- `git diff --shortstat` against the base: +63 -1 for the PR today, +46 -1 for the revision. The two handlers
  and the filter entry are unchanged; the tests are smaller and the commit message is new.
- PR title after the push: the commit subject plus the tag, "Sync guivm and audiovm tags after cloning
  properties [bug:mid]" (see "Kind" below).
- No review and no comment by a person on the PR (one Codecov bot comment) or on the issue.

## Kind: needs a new judgement

The title carries `[bug:mid]`. The kind sweep of 14 Dec kept `bug` because the proof of 12 Dec "showed stale
... tags ..., not an unauthorized cross-qube RPC". The live run of 14 Dec now shows such a call, so the kind
judge has to look again. The four grounds as far as the evidence goes:

- Attacker: a GUI qube or audio qube that isn't fully trusted (a compromised sys-gui, for example). It
  controls the calls that policy grants it for qubes carrying its tag.
- Boundary: it gets those calls for a disposable that the user assigned to dom0's GUI or to none. The GUI
  domain setup (`qvm/template-gui.jinja` in qubes-mgmt-salt-dom0-virtual-machines) grants by
  `@tag:guivm-<name>`, among others, `qubes.StartApp`, clipboard copy and paste, `admin.vm.List` and
  `admin.Events`.
- Precondition: a GUI or audio domain is the system default, and a disposable template is set to a different
  one or to none. Both are opt-in, and the combination is rare.
- Shown: with a policy line of the same form for `admin.vm.List`, the call from the GUI qube to such a
  disposable was answered without the commit and refused with it. Not shown: the other grants of the shipped
  setup, which depend on the same tag.

## Corrections other texts need

- The PR body of 12 Dec describes the old commit and the bare-metal run of 12 Dec (`e2e-l1-*` qube names,
  head `2e89e6fd`). All of it is replaced.
- QubesOS/qubes-issues#11371 (ours) is still correct in substance. Its Expected section names the mechanism
  ("`clone-properties` updates ...") instead of the behaviour.

## Models (for the model line)

| Step | Model |
|---|---|
| finding | not recorded (the attribution record names no session) |
| patch | Claude Fable 5.2 (this commit: the two handlers kept, tests and message rewritten); the commit it replaces was written by Claude Opus 5.5 |
| verification | Claude Fable 5.2 (unit arms, CI and the live run of 14 Dec); the live run of 12 Dec on the old commit was by Claude Opus 5.5 |
| review | council RCW2B-1014: GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 in four rounds (shape of the old tree, two patch rounds, shape of the final tree) |
| text | to be written; the current body is by Claude Opus 5.5 and Gemini 4 Neon |
