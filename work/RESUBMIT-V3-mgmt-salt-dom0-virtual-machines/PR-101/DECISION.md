# PR #101 decision: rewrite (smaller)

PR: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101, open, head
400dd3cbb7e2f77a5b4c4f79e71c40dd89ff7561, base main e0836d5424d9 (upstream tip). No reviews or comments.

## What the PR does now

One commit, two files, +10 -6. Each of `pillar/qvm/sys-gui-vnc.sls` and `pillar/qvm/sys-gui-gpu.sls`:
1. single-quotes the `password-hash:` value, so a locked (`!!`, `!<hash>`) or `*` shadow field no longer
   breaks dom0's pillar render;
2. replaces the fallback for an empty shadow field (the hash of `123456`) with `!`, with a 3-line comment.

## Decision: keep change 1, drop change 2, rewrite the commit in this lane

- Change 2 is a second, separate behaviour change (C1.6, C3.3), so it leaves this PR:
  - The `123456` fallback is a deliberate default of the formula's author (commented "Default password is set
    to '123456'"), and no user or maintainer asked to change it. The issue as it will read after the pending
    edit covers only the render failure.
  - Replacing it with `!` locks the GUI qube's `user` password. For sys-gui-gpu, whose pillar top
    (`pillar/qvm/sys-gui-gpu.top`) also assigns the file to the qube `sys-gui-gpu`, that would block
    the greeter login and screen unlock there until a dom0 password is set and the state applied again.
    That trade-off is the maintainers' call and needs its own report.
  - For sys-gui-vnc the pillar top assigns the file to dom0 only, and the earlier proof (`t101b.log`, tracker
    proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__101) showed no key in the pillar built for that
    qube with either file. So there the fallback had no observed effect.
  (Corrected after shape round 2: an earlier version of this note said both tops were dom0-only; GPT 6.3 Astra
  pointed to `pillar/qvm/sys-gui-gpu.top:8-9`.) Both observations are in the lane's tracker note.
- Change 1 is the bug users can hit: with the pillar top enabled, any dom0 Salt run fails to render
  the pillar when the first `qubes` user's password field is locked or `*`. That is the issue as it now reads
  (QubesOS/qubes-issues#11389, pending issue edit). The fix is two characters per file, in the file's own idiom
  (`admin-global-permissions: 'rwx'` in the same file, `password: '!!'` in qvm/sys-gui-template.sls).
- Rewrite rather than keep: the old commit's added lines are only partly tied to a transcript
  (RESUBMIT-ATTRIB/attribution.json: an Opus 5.5 session wrote 3 of its 5 distinct added lines; the rest has
  no transcript), its commit message carries test narration and the old two-part subject. Every line of the
  new commit is written in this session by Claude Opus 5.5. No earlier rework of #101 exists (no held or done
  item for it).
- Tests: the repository has no unit tests and CI only builds the RPM (guide, section 3), so there is no
  test commit to split. Verification is the dom0 render run, done again on the new tree (perf2bm,
  bare-metal Qubes OS 4.3.2, KSM off).
- Title: `Quote password hash in sys-gui pillars [bug:low]` (the old title names the dropped change).
  Kind and priority stay `bug:low` (no security claim; locked dom0 user passwords are rare).

## Side effects to tell the judge
- The pending issue edit RESUBMIT-V3-ISSUES-qi-11-qubes-issues-11389 says #101 "also gives `!` instead of the
  hash of `123456`". If this revision is applied, that sentence must go (it should read only that #101 quotes
  the hash). Noted in the queue item.

## Diff size
- before: 2 files changed, 10 insertions(+), 6 deletions(-)
- after: see SUMMARY.md (expected 2 files changed, 2 insertions(+), 2 deletions(-))
