# QubesOS/qubes-core-agent-linux#712: decision

**Rewrite.** The posted head ba4c3a6e (4 files, +740 -1) is replaced by one commit, d2ff8498ad7b4d9099a693cff0e2caf6f9d463ab
(tree a65edfa3e1f2797cc69a39ff010731d0e4d99625, 1 file, +27). Claude Fable 5.2 decided this and wrote the commit as code
author on 14 Dec (ca6cb7d9). Claude Opus 5.5 made the changes of rounds 3 and 4, listed at the end: first during a
provider fallback, then under the user's writer rule of 15 Dec (Opus 5.5 writes while Fable 5.2 and 5.1 are
unavailable).

Security grounds (unchanged, as on the PR since the judge edit of 14 Dec): an attacker who controls one of the
template's update mirrors can get a package of their choice installed in a community Arch template and every qube
based on it, because pacman trusts a master key whose secret part ships in the public template package. Affected:
templates built since qubes-builder-archlinux f077e5e (January 2021), their clones and standalones. Also a qube
based on the template can read that secret key from the root volume. Shown on Qubes OS 4.3.2 with the published
template: a repository signed with that key was accepted before the upgrade and refused after it.

## Why the posted code doesn't stay

- A 719-line program, an ALPM hook and an fstab change for a one-time repair of an installed system (C3.2). The
  list of the eight published fingerprints covers only those builds; the hook wipes a key that the ramfs already
  keeps off the disk.
- The repository makes such repairs inline in the scriptlet, a few lines each (archlinux/PKGBUILD.install lines
  76-110), and the maintainers' own code for this keyring adds to it and never empties it (qubes-meta-packages,
  `populate_keyring()`).

## Owner and the change

`post_upgrade()` of the qubes-vm-core scriptlet owns one-time repairs of an installed qube, and qubes-vm-core owns
the ramfs line meant to keep the key off the disk. If private-keys-v1.d is a ramfs, a bind mount shows the root
volume below it. For each key file there: find the key with that keygrip, run `pacman-key --init` and `--populate`
so the keys of the installed keyrings get a local signature from a master key that exists only in the ramfs, then
delete the old key through `pacman-key --delete`, which also updates the trust database, and then its file. If
signing fails, nothing is deleted and the next upgrade tries again; any failure prints one line on stderr. Keys
added by hand stay valid. The ramfs test and the two pacman-key calls are the ones of the maintainers'
`populate_keyring()`.

One place per idea: `pacman-key --init/--populate` in this repository: 0 places on base, 1 on head.

## Council (RCALW2B-712)

| Round | Kind | Tree | Result | What changed after it |
|---|---|---|---|---|
| 1 | plan | - | blocking, 10 points | design moved from a reset of the keyring to removing the one key |
| 2 | patch | 88d5a439 | incomplete (one critique) | sign first, delete only when that worked |
| 3 | patch | 2cdbb67e | blocking, 4 points | deletion through `pacman-key --delete` (stale trust database) |
| 4 | patch | 4503dc03 | blocking, 3 points | two overclaims in the messages; `--no-permission-warning` back; success line to stdout |
| 5 | patch, arbiter | a65edfa3 | clean, 3 valid; all three side with the author on the three open points | none |
| 6 | shape | a65edfa3 | clean, 3 valid: ship | none |

Every point of every round is answered in that round's RESPONSES.md. PLAN.md has the options and the decision record.

## Tests and proof

- `./run-tests` (35 tests OK) and CI's shellcheck line (113 files clean) on main and on d2ff8498
  (ci-logs/main-573c5c05.txt, ci-logs/pr712-d2ff8498.txt).
- Container cases 1-11 with the final tree's scriptlet on the keyring of the published R4.3 build 202608190001 and of
  the R4.2 build 202309141139, each with its own Qubes repository (real-run6-d2ff8498.txt,
  real-run6-r4.2-d2ff8498.txt).
- Arch packages built with makepkg from v4.3.48 plus the commit (4d493d6c, pkgrel 5; its PKGBUILD.install is
  byte-identical to the final tree's, sha256 28ab56af...). main is version 4.4.2 and needs qubes-vm-qrexec 4.4,
  while the R4.3 repositories carry 4.3.15 at most. PKGBUILD.install is the same on v4.3.48 and main (sha256
  96d7bb2b...).
- Live, private nested Qubes OS 4.3.2 lab, the published template archlinux 4.3.0-202608190001, each arm on a fresh
  clone: control package 4.3.48-1 (twice), then the final package 4.3.48-5: upgrade with a second upgrade, a restart
  and an app qube; the normal-user check right after the upgrade; a hand-added key; one transaction with
  archlinux-keyring; a full `pacman -Syu`. Proof folder for publication:
  proof-for-publish/QubesOS__qubes-core-agent-linux__712-arch-keyring/.

## Size

`git diff --shortstat` against main: posted head 4 files changed, 740 insertions(+), 1 deletion(-). The revision went
30 (88d5a439), 29 (ca6cb7d9), 28 (a365a8e0), 27 (d2ff8498) insertions, 1 file; it never grew after a review.

## Limits

- A system where only the key file was deleted by hand, with the keyring left as it was, is not detected.
- The directory below the ramfs stays a normal directory; the fail-safe mode for new images is the builder's
  (QubesOS/qubes-builder-archlinux#83). A custom GPGDir in pacman.conf is not handled.
- The first upgrade must happen while the ramfs is mounted, as it is in every running template.
- If signing works and the deletion fails, the next upgrade in a new boot creates one more ramfs master key; this
  changes no trust.
- No R4.2 template ran live: its keyring ran in the container cases, with current pacman and gnupg.

## Shape review

Council RCALW2B-712, round 6, `--kind shape`, on tree a65edfa3e1f2797cc69a39ff010731d0e4d99625 (TREE.txt in the
round folder): clean. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon say ship, with no blocking point. All three
are from other model families than the code's authors. They find one owner (`post_upgrade()`), each step in one
place, no repository helper that does part of it, nothing to delete and nothing beyond the bug. Every point is
answered in round-6/RESPONSES.md. `style-check --kind shape` on this tree: 0 failures, 0 warnings. It skips .install
files; `git diff --numstat` gives 27 0.

## Who wrote which line

- Claude Fable 5.2: commit ca6cb7d9, the design, the block in `post_upgrade()`, its comments and the first commit
  message.
- Claude Opus 5.5, round 3 (provider fallback, 14 Dec): the deletion through `pacman-key --delete` instead of
  `gpg --delete-keys`, the single-use `gpg` array inlined, the comment's second parenthetical made a sentence.
- Claude Opus 5.5, round 4 (writer rule of 15 Dec): `--no-permission-warning` restored on the gpg listing, the
  success line on stdout, one failure line instead of two, and the commit message's two paragraphs rewritten.
