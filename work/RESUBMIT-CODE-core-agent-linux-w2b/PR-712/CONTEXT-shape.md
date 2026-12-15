# Context for the shape review: QubesOS/qubes-core-agent-linux#712, final tree

The artifact is `0001-archlinux-stop-trusting-the-published-pacman-master-.patch`: the one commit d2ff8498 that would
replace the PR's single commit (ba4c3a6e). It sits on main 573c5c05. Its tree is
a65edfa3e1f2797cc69a39ff010731d0e4d99625. This is the tree that would ship. Claude Fable 5.2 wrote the commit's first
version (ca6cb7d9); Claude Opus 5.5 made the round-3 and round-4 changes. Both are Anthropic models, so this review
counts only from critics of other families.

`git diff --shortstat` against main: posted head 4 files changed, 740 insertions(+), 1 deletion(-); this commit
1 file changed, 27 insertions(+). Changed non-test lines counted by hand: 27 (`git diff --numstat`: 27 0); the
mechanical shape check skips .install files and reports 0.

Council record before this round: plan round 1 (blocking, answered), patch round 2 (incomplete, answered), patch
round 3 (blocking, answered), patch round 4 (blocking, answered: two message overclaims fixed, the permission warning
removed, the success line on stdout), arbiter round 5 (clean: all three critics sided with the author on the three
open points). The answers are in round-4-RESPONSES.md and round-5-RESPONSES.md here; CONTEXT-patch-r5.md has the
tree's test results. Read them.

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr712 (commit d2ff8498). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either.
- The touched function in full: archlinux/PKGBUILD.install, `post_upgrade()`, lines 396-433. The file's other one-time
  repairs: lines 76-110.
- The maintainers' scriptlet for this keyring: qubes-meta-packages archlinux/PKGBUILD-repo.install, `populate_keyring()`
  (https://github.com/QubesOS/qubes-meta-packages/blob/main/archlinux/PKGBUILD-repo.install#L51-L66), and this
  repository's archlinux/PKGBUILD-keyring.install (`pacman-key --populate qubesos-vm`).
- Container cases 1-11 on this tree: work/arch-harness/real-run6-d2ff8498.txt (R4.3 keyring) and
  real-run6-r4.2-d2ff8498.txt (R4.2 keyring).
- Live logs of the final package (pkgrel 5, built from v4.3.48 plus this commit, the same PKGBUILD.install):
  out/PR-712/logs/live-final/arm-patched5.log, arm-nonroot5.log, arm-patched-hand5.log, arm-together5.log,
  arm-full-upgrade5.log.

## Live results on the final package

The published template archlinux 4.3.0-202608190001, each arm on a fresh clone, Qubes OS 4.3.2:

| Arm | Result |
|---|---|
| upgrade, second upgrade, restart, app qube | published key removed; test package from a repository signed with it refused; Arch and Qubes packages verify; no permission warning; the removal line on stdout |
| normal user right after the upgrade, template and app qube | `tru::1`, `pacman-key -l` exit 0 |
| key added by hand before the upgrade | validity `f` after the upgrade, a second upgrade, a restart and in an app qube; its package verifies |
| one transaction with archlinux-keyring | archlinux-keyring's own `--populate` fails first, then the repair; 85 valid keys; published key gone, also after a restart |
| full `pacman -Syu`, then a restart | 308 packages upgraded, 30 installed, exit 0, every package verified by the repaired keyring; published key still gone and the test package refused after it and after a restart (two earlier tries stopped at the database download on connect timeouts, before any package changed) |

## Mechanical gate (style-check, on this tree)

`--kind shape`: 0 failures, 0 warnings (tree a65edfa3). `--kind commit-msg`: 0 failures, 0 warnings.
