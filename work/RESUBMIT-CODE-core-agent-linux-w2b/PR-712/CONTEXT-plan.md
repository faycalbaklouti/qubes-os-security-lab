# Context for the plan round: revision of QubesOS/qubes-core-agent-linux#712

The artifact is PLAN.md. No code of the revision exists yet. The author of the plan is Claude Fable 5.2.

Read-only material on this host:

- The repository at main 573c5c05: /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/work/repo. Don't edit it; search it
  as you like.
  - archlinux/PKGBUILD.install (460 lines; `update_qubesconfig()` lines 75-155, `post_install()` 356-392,
    `post_upgrade()` 396-406)
  - archlinux/PKGBUILD.in (the ramfs line of `fstab.qubes` is lines 116-119; the keyring package is lines 205-215)
  - archlinux/PKGBUILD-keyring.install (the other scriptlet that calls pacman-key)
  - CI: .gitlab-ci.yml (shellcheck runs on every file with a sh or bash shebang, which includes PKGBUILD.install)
- The posted PR (head ba4c3a6e, +740 -1): its text and commit message in
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/PR-712.txt, its diff in
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/QubesOS__qubes-core-agent-linux__712.diff. No person has
  reviewed or commented on it (only Codecov).
- The issue with every comment, including the Arch Linux maintainer's and marmarek's:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/ISSUE-11350.txt
- The companion PR for new builds, QubesOS/qubes-builder-archlinux#83:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/QubesOS__qubes-builder-archlinux__83.diff
- The comments of QubesOS/qubes-issues#11196 ("There is no secret key available to sign with" on every
  archlinux-keyring update), with marmarek's three answers:
  /srv/lanes/RESUBMIT-CODE-core-agent-linux-w2b/snap/issue-11196-comments.json
- The earlier live proof of the posted head (bare-metal Qubes OS 4.3.2):
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2fae82546b84e4658b259ca82d71b945f1c06777/proofs/QubesOS__qubes-core-agent-linux__712/README.md

How the state looks in a published template (from that proof): the root volume has
`/etc/pacman.d/gnupg/private-keys-v1.d/<keygrip>.key` (directory mode 0700, not immutable, no README);
`pubring.gpg` holds that master key with ultimate ownertrust and its local signatures on the Arch master keys and
the Qubes key; `/etc/fstab` mounts a ramfs over `private-keys-v1.d`, so a running template sees an empty directory
there and `pacman-key --populate` fails with "There is no secret key available to sign with" until someone runs
`pacman-key --init`.

Standing decisions that frame the plan (not open for this round): the PR exists and is being brought in line with
the rules of 14 Dec as a revision; the kind tag is `[sec:high]`, set by a judge after the maintainers labelled the
issue `security`; a judge decides later what is pushed and when.
