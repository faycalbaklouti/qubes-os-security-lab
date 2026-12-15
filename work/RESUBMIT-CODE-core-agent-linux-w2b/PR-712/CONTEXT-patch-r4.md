# Context for patch round 4: revision of QubesOS/qubes-core-agent-linux#712

The artifact is `0001-archlinux-stop-trusting-the-published-pacman-master-.patch`: the one commit a365a8e0 that
would replace the PR's single commit (ba4c3a6e, +740 -1). It sits on main 573c5c05. Its tree is
4503dc0389c81998a1da26dccb084b9c198fcc26.

`git diff --shortstat` against main: posted head 4 files changed, 740 insertions(+), 1 deletion(-); round 3's commit
ca6cb7d9 1 file changed, 29 insertions(+); this commit 1 file changed, 28 insertions(+).

## What changed since round 3

Round 3 blocked on four points; round-3-RESPONSES.md answers every point of every critic. Read it. The code changes:

- The old key is deleted with `pacman-key --gpgdir "$gnupg" --delete "$fpr"` instead of `gpg --delete-keys`. With
  `gpg --delete-keys` the trust database stayed stale (`tru:o:1`), and `pacman-key -l` as a normal user failed with
  "can't create lock" until root ran gpg again (container case 10 on ca6cb7d9). `pacman-key --delete` updates the
  trust database itself.
- The single-use `gpg` array is gone; the comment's second parenthetical is its own sentence; the failure message is
  two sentences.
- Commit message: "a master key that exists only in the ramfs" (not "new"), and one sentence on what happens when
  pacman-key fails.

## Read-only material on this host

- The tree: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/pr712 (commit a365a8e0). The base:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo (main 573c5c05). Don't edit either.
- The touched function in full: archlinux/PKGBUILD.install, `post_upgrade()`, lines 396-434.
- The maintainers' scriptlet for this keyring: qubes-meta-packages archlinux/PKGBUILD-repo.install, `populate_keyring()`
  (https://github.com/QubesOS/qubes-meta-packages/blob/main/archlinux/PKGBUILD-repo.install#L51-L66).
- The issue and its comments: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/ISSUE-11350.txt.
- Logs: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/out/PR-712/logs/ (live/ = pkgrel 1 and 3 arms, live-final/ =
  pkgrel 4 arms of this commit) and /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/arch-harness/.

## Results on this tree

- CI's test job commands in a Fedora 44 container: `./run-tests` 35 tests pass, CI's shellcheck line is clean over 113
  files (out/ci-logs/pr712-a365a8e0.txt; main gives the same, main-573c5c05.txt).
- `style-check --kind commit-msg` and `--kind shape`: 0 failures, 0 warnings (two low INFO prompts on the message).
- Container cases 1-10 on the keyring of the published build 202608190001, with this commit's PKGBUILD.install
  sourced (sha256 41c245c8...): work/arch-harness/real-run5-proto.txt. Cases 1-9 give the round-3 results; case 10
  now gives `tru::1` and `pacman-key -l` exit 0 as a normal user right after the upgrade.
- Arch packages built with makepkg from v4.3.48 plus this commit (pkgrel 4; work/build/arch-pr712c/). The installed
  qubes-vm-core scriptlet's sha256 is 41c245c8..., the same as this tree's file.
- Live, private nested Qubes OS 4.3.2 lab (dom0 qubes-core-dom0 4.3.53, Xen 4.19.6), the published template archlinux
  4.3.0-202608190001, each arm on a fresh clone, pkgrel 4 (out/PR-712/logs/live-final/):

| Arm | after it | published key | test package (repo signed with it, `SigLevel = Required`) | Arch and Qubes packages |
|---|---|---|---|---|
| upgrade, template shut down at once, then an app qube | `tru::1`, `pacman-key -l` as a user exit 0, in the template and in the app qube | gone | refused: key unknown | verify |
| one transaction with archlinux-keyring 20260727 -> 20261204 | archlinux-keyring's own `--populate` fails first ("There is no secret key available to sign with"), as on every published template; then the repair; 85 valid keys | gone, also after a restart | refused | verify |
| full `pacman -Syu` of that template (307 upgraded, 30 installed, exit 0), then a restart | 85 valid keys | gone | refused | verify |

- The control arms (4.3.48-1, before and on a fresh clone again) are in logs/live/ from round 3; the control package
  doesn't contain this commit, so they stand: key file present, published key trusted, test package installed.

## The question for this round

Round 4 is the last patch round before the shape round. Judge the commit as it is: correctness of `post_upgrade()`
on the cases above and on the cases you think are missing, the commit message, and whether anything in the diff is
beyond the bug.

## Who wrote what

Code and commit message: Claude Fable 5.2 (ca6cb7d9), with the round-3 changes listed above by Claude Opus 5.5 during
a provider fallback. This context: Claude Opus 5.5.
