# Context for the patch round: revision of QubesOS/qubes-core-agent-linux#712

The artifact is `0001-archlinux-stop-trusting-the-published-pacman-master-key.patch`: the one commit (88d5a439)
that would replace the PR's single commit (ba4c3a6e, +740 -1). It sits on main 573c5c05. Its tree is
cd21765a46c925b1c6ad9f63508ead605e1ce5fa. Claude Fable 5.2 wrote it.

`git diff --shortstat` against main: posted head 4 files changed, 740 insertions(+), 1 deletion(-); this commit
1 file changed, 30 insertions(+).

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr712 (commit 88d5a439). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either; search them as you like.
- The touched function in full: archlinux/PKGBUILD.install, `post_upgrade()`, lines 396-436. Everything added is
  inside it.
- PLAN.md (the version after the plan round, with the decision record) and round-1-RESPONSES.md (the answer to
  every point of round 1). Read both: the design changed after round 1 from a reset of the keyring to the removal
  of the one published key, and the responses say why.
- The maintainers' own scriptlet for this keyring, in another repository:
  https://github.com/QubesOS/qubes-meta-packages/blob/main/archlinux/PKGBUILD-repo.install (`populate_keyring()`,
  lines 51-66).
- The issue with every comment: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/ISSUE-11350.txt. The comments
  of QubesOS/qubes-issues#11196: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/issue-11196-comments.json.
- The posted PR: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/PR-712.txt and
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/QubesOS__qubes-core-agent-linux__712.diff. No person has
  reviewed or commented on it.

## What the commit does

In `post_upgrade()` of the qubes-vm-core scriptlet: if `private-keys-v1.d` is on a ramfs, bind-mount the keyring
directory to look at the root volume below it. For each key file found there, find the key with that keygrip in
the keyring, delete it with gpg (which also clears its ownertrust), and delete the file. If a key was removed,
print one line and run `pacman-key --init` and `pacman-key --populate`, so the keys of the installed keyrings get
a local signature from a master key that exists only in the ramfs. If that fails, print the two commands.

## Results on this tree

- CI's test job commands in a Fedora 44 container: `./run-tests` 35 tests pass, CI's shellcheck line is clean over
  113 files (PKGBUILD.install is one of them), on main and on this tree
  (/srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/ci/logs/main-573c5c05.txt and pr712-bbd9e5d2.txt; bbd9e5d2
  is the same tree with an earlier wording of the message).
- Eight container cases on the keyring of the published build 202608190001, with the real scriptlet sourced and
  `post_upgrade` called (the other functions it calls are stubbed):
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/out/PR-712/logs/container-cases-tree-cd21765a.txt, scripts
  harness.sh and real.sh next to it. Container tier, Arch Linux image with pacman 7.1.0 and gnupg 2.4.9.

  | Case | Result |
  |---|---|
  | 1. no ramfs (a build chroot) | nothing changes |
  | 2. a tmpfs instead of the ramfs | nothing changes |
  | 3. the published template when it runs | before: a signature made with the published key verifies, "[ultimate]". After: key file gone from the root volume, key and its ownertrust gone from the keyring, the signature fails with "No public key"; pacman downloads and verifies a real Arch package and a real Qubes package before and after; 83 valid keys before and after |
  | 4. run again | keyring and ramfs key unchanged |
  | 5. after a restart (ramfs empty) | nothing is regenerated; same checks pass |
  | 6. the user created a master key in this boot and added a key by hand | the hand-added key stays valid and a signature made with it verifies, also after a restart; no new master key is generated |
  | 7. a clean system (README, mode 0000, immutable, under the ramfs) | keyring unchanged |
  | 8. `pacman-key --populate archlinux`, as the archlinux-keyring package runs it | fails before the repair ("There is no secret key available to sign with"), succeeds after it |

- The same cases with a throwaway prototype of the reset design, for comparison: logs/container-prototype-A-reset.txt
  (case 6: the hand-added key is gone and its signature is refused).
- Arch packages build with `makepkg` from v4.3.48 (control, pkgrel 1) and from v4.3.48 plus this change (pkgrel 2).
  PKGBUILD.install is identical on v4.3.48, release4.3 and main, and the changed file has the same sha256 on both
  bases (77b7307c...).
- Not done yet when this round started: the live run on Qubes OS 4.3.2 with the published template (control
  package, patched package, control again; the test package signed with the published key; `pacman -Syu`; an app
  qube). It runs in a private nested lab while this round is read. A problem found there changes the code and
  brings a new round.

## Mechanical gate

`style-check --kind commit-msg`: no failure, no warning. `style-check --kind shape`: no failure, no warning (it
counts 0 code lines because it doesn't take `PKGBUILD.install` for code; `git diff --numstat` gives 30 added, 0
removed, of which 5 are comment lines and 2 are blank).
