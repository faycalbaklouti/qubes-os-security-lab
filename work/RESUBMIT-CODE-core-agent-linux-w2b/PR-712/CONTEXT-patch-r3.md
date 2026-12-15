# Context for patch round 3: revision of QubesOS/qubes-core-agent-linux#712

The artifact is `0001-archlinux-stop-trusting-the-published-pacman-master-.patch`: the one commit (ca6cb7d9) that
would replace the PR's single commit (ba4c3a6e, +740 -1). It sits on main 573c5c05. Its tree is
2cdbb67ecb9be50b4c9aa17424a2054d46be194b. Claude Fable 5.2 wrote it.

`git diff --shortstat` against main: posted head 4 files changed, 740 insertions(+), 1 deletion(-); round 2's commit
1 file changed, 30 insertions(+); this commit 1 file changed, 29 insertions(+).

## What changed since round 2

Round 2 was incomplete: only Claude Opus 5.5 answered. Its first blocking point changed the code: the keys of the
installed keyrings are now signed with a master key that exists only in the ramfs before the old key is deleted, and
nothing is deleted when that fails. The comment and the commit message were rewritten as it asked. Its second
blocking point, the live run, is answered below. round-2-RESPONSES.md answers every point; PLAN.md has the decision
record. Read both.

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr712 (commit ca6cb7d9). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either.
- The touched function in full: archlinux/PKGBUILD.install, `post_upgrade()`, lines 396-435.
- The maintainers' scriptlet for this keyring: qubes-meta-packages archlinux/PKGBUILD-repo.install, `populate_keyring()`
  (https://github.com/QubesOS/qubes-meta-packages/blob/main/archlinux/PKGBUILD-repo.install#L51-L66).
- Container cases: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/arch-harness/real-run3.txt (harness.sh, real.sh).
- The issue and its comments: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/ISSUE-11350.txt.

## Results on this tree

- CI's test job commands in a Fedora 44 container: `./run-tests` 35 tests pass and CI's shellcheck line is clean over
  113 files (PKGBUILD.install among them), on main and on this commit (work/ci/logs/pr712-ca6cb7d9.txt).
- `style-check --kind commit-msg` and `--kind shape`: no failure, no warning.
- Container cases on the keyring of the published build 202608190001, real scriptlet sourced (real-run3.txt): no ramfs,
  tmpfs, the published template, a second run, after a restart, a hand-added key, a clean system, the keyring package's
  own `--populate` before and after, and a failing `--populate`. All as in round 2, and case 9 now shows that a failure
  leaves the old key trusted with updates working, and that the next run finishes the repair.
- Arch packages built with makepkg: v4.3.48 (control, pkgrel 1) and v4.3.48 plus this commit (pkgrel 3). The installed
  scriptlet's sha256 equals the tree's file (12afd9c5...).
- Live, private nested Qubes OS 4.3.2 lab, the published template archlinux 4.3.0-202608190001 (community-testing),
  each arm on a fresh clone. A test repository signed with the published key, `SigLevel = Required`:

| Arm | key file below the ramfs | published key trusted | test package from that repository | Arch and Qubes packages |
|---|---|---|---|---|
| published template, before any upgrade | present | yes | installed | verify |
| control package 4.3.48-1, after upgrade and restart | present | yes | installed | verify |
| this commit 4.3.48-3, after upgrade | gone | no | refused: key unknown | verify |
| this commit, after a restart, and in an app qube | gone | no | refused | verify |
| control package again, on a fresh clone | present | yes | installed | verify |

- With a key the user added by hand before the upgrade, it stays valid and its signature verifies after the repair.
- A second upgrade with this commit changes nothing. Every arm's log has the scriptlet hash and the package versions.
- One transaction that upgrades archlinux-keyring together with qubes-vm-core runs while this round is read.
- A full `pacman -Syu` of the four-month-old template could not run: the lab's mirror downloads timed out.

## Who wrote what

Code and commit message: Claude Fable 5.2. This context: Claude Opus 5.5 after a provider fallback; no code.
