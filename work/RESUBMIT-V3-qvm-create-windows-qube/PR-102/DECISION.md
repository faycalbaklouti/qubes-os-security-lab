# QubesOS/qvm-create-windows-qube#102: decision

Decision: **rewrite (shrink)**. The branch keeps only the security fix, the one-line change of the signature check in
`install.sh`. The two cleanup traps leave this PR and become a tracker note.

Written by Claude Opus 5.5 (this lane), 2026-12-16.

## State read (2026-12-16 ~01:30 UTC)

- PR open, not draft, mergeable, head `4f27f2907e96e6a46c096a0fbdcbe60687e79b38` (one commit), base `master`
  `3da35c5dba0de1ba081d6803a5ab701513223972` (still the upstream tip; `git ls-remote` of both the QubesOS URL and the
  old ElliotKillick URL that install.sh clones returns it). No reviews, no comments, no labels. The linked issue
  QubesOS/qubes-issues#11392 has no comments; labels `C: windows-vm`, `P: default`, `needs diagnosis`, `pr submitted`,
  `affects-4.3`. Title tag `[sec:mid]` confirmed by the cross-family check SEC-KIND-XFAM on 14 Dec.
- Source: GITHUB-SNAPSHOT taken 2026-12-16T00:55:17Z, and the branch fetched with `git fetch origin pull/102/head`.
- `git diff --shortstat` against the base before this rework: `2 files changed, 17 insertions(+), 8 deletions(-)`.

## What the head does

One commit with three changes:
1. `install.sh`: `git verify-commit HEAD` instead of `git verify-commit $(git rev-list --max-parents=0 HEAD)`. This is
   the fix for #11392: the old check verifies the signed 2019 root commit, so any commit on top of it passes, and
   `install.sh` then copies `qvm-create-windows-qube` from that unverified HEAD into dom0 `/usr/bin`.
2. `install.sh`: an `EXIT` trap that clears the resources qube's NetVM when the script stops early.
3. `qvm-create-windows-qube`: a new `cleanup_policy()` function and an `EXIT` trap that removes the temporary
   `qubes.Filecopy` allow rule when the script stops early.

## Why shrink

- One problem per PR (qubes-code-quality C1.6): the live body needs "It also cleans up on errors and Ctrl-C". This
  repository's maintainers closed PR #40 for bundling and had it split into #42 and #43 (repository guide, sections 6-8).
- No behaviour change beyond the bug (C3.3) and the smallest diff (C3.1): changes 2 and 3 alter failure paths that the
  signature problem doesn't need. Without them the diff is 1 line.
- Changes 2 and 3 are reliability fixes without a demonstrated security impact (a leftover NetVM on the resources qube;
  a leftover allow rule from the resources qube to the new Windows qube, which the resources qube already feeds), found
  by code analysis, not reported by users. Non-security submissions are stopped (user, 14 Dec), and marmarek asked on
  qubes-devel (msg06016) to put problems users reported before findings from code analysis. So they go to our tracker as a note
  with the patch hunks and the logs we already have (proof folder at tracker `88e9672`: `install-*-clonefail.log`,
  `install-*-ctrlc.log`, `cw-err-*.log`).

## Owner note (C1.2)

1. Owner: the signature check in `install.sh` (line 119), the one place that decides whether the clone is trusted
   before line 131 copies `qvm-create-windows-qube` into dom0.
2. Existing pieces reused: the same `gpg --import maintainers.asc` and `git verify-commit`; nothing new.
3. Sibling entry points: none. `git grep -E 'verify-commit|max-parents|rev-list|git pull|git fetch|maintainers.asc|verify-tag|Good signature'`
   on master finds only `install.sh:118-119`; the README's install and update steps run `install.sh`.
4. Places this patch will change: `install.sh:119`.

Duplication count: `git verify-commit`: 1 place on base, 1 on head.

## Must keep working (C1.5)

- The genuine upstream tip passes and installs: all 16 most recent master commits, including fepitre's locally signed
  merge `c8a9cb0`, carry signatures from keys in `maintainers.asc` (`%G?` = `U` with only `maintainers.asc` imported;
  checked 2026-12-16 on the lab host's clone).
- The "Good signature" line is still printed for the user to check, now for the commit that is installed.
- The resources qube's git and gpg: the command is unchanged apart from its argument, so the template's tools do the
  same work as before.

## Tests and commits

The repository has no unit tests (guide: Fixtures none); CI is the shellcheck lint. So there is no test commit to split,
and the branch is one commit. The commit message is rewritten: the old one said "Not run on a live dom0" (stale since
the 12 Dec end-to-end run) and carried test narration; the new one follows the repository's style (`install.sh:` prefix
with a capital after the colon, as in `dfde283` and `80338ee`; a body explaining the failure; `Fixes` line last).

## Proof

The tree changes (install.sh loses the trap line, qvm-create-windows-qube returns to base), so the `install.sh` runs are
repeated on the exact tree: stock with a tampered tip, this branch with a tampered tip, this branch with the genuine tip
(normal use), and the branch with the fix reverted. The earlier Windows runs of `qvm-create-windows-qube` no longer
apply: that file is unchanged now.

## Left out, recorded elsewhere

- Tracker note: the two cleanup traps (what breaks, how to see it, the hunks, the 12 Dec results).
- Issue #11392's live body still describes the two cleanup problems and the earlier mocked runs. The issue-rework lane
  RESUBMIT-ISSUES-qi-6 already wrote a new body (`ISSUE-qubes-issues-11392/body.md`, 15 Dec) that keeps only the
  signature problem and points to this PR, so this lane does not queue a second edit (no duplicate submissions). That
  body is not queued yet: its council round 4 has one open blocking point. The PR keeps `Fixes QubesOS/qubes-issues#11392`
  (the issue's title is exactly what this fixes); the queue item names the dependency.

## Who wrote what before today (RESUBMIT-ATTRIB `attribution.json`)

Finding: unknown. Patch of the 12 Dec head `4f27f290`: Gemini 4 Neon and Gemini 4 Carbon. Original PR text: Gemini 4
Neon. 12 Dec verification (proof at tracker `88e9672`): Claude Opus 5.5. This rework replaces the commit: rebuilt from
master by Claude Opus 5.5 with its own message; its one changed line can only read `git verify-commit HEAD`, so it
matches the line of the earlier head.
