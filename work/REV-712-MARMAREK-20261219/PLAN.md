# PLAN: answer marmarek's review of QubesOS/qubes-core-agent-linux#712

## Problem

marmarek asks on `archlinux/PKGBUILD.install` line 419 (review comment 4989163700, CHANGES_REQUESTED): "Why `--gpgdir`? The
intention is to adjust keyring that pacman will use, regardless of its location, no?" The posted head passes
`--gpgdir /etc/pacman.d/gnupg` to the three `pacman-key` calls, so with GPGDir moved in pacman.conf the repair changes a keyring
pacman doesn't read, and pacman keeps trusting the published key there.

## Why the head has it, and what pacman-key does without it

- The 14 Dec plan round (RCALW2B-712 round 1, GPT blocking point 4, "the check doesn't establish which keyring is active") was
  answered by naming the checked directory in every call. No published build sets GPGDir.
- pacman 7.1.0 `/usr/bin/pacman-key` line 709: `PACMAN_KEYRING_DIR=${PACMAN_KEYRING_DIR:-$(pacman-conf --config="$CONFIG" gpgdir)}`,
  so without `--gpgdir` it uses GPGDir from /etc/pacman.conf, the keyring pacman uses.
- The ramfs is this package's: `archlinux/PKGBUILD.in:116-119` writes the fixed path `/etc/pacman.d/gnupg/private-keys-v1.d` into
  fstab.qubes (marmarek, 66c561eb). The published key file sits below that mount.

## Owner note

1. Owner: `post_upgrade()` of the qubes-vm-core scriptlet (one-time repairs of an installed qube); pacman's configuration owns which
   keyring is used, and `pacman-key` resolves it itself.
2. Existing code doing part of it: marmarek's `populate_keyring()` in qubes-meta-packages `archlinux/PKGBUILD-repo.install`
   (96abff3, 29 Dec 2020) checks `df --output=fstype etc/pacman.d/gnupg/private-keys-v1.d` = ramfs at the fixed path, then runs
   `pacman-key --init` and `--populate` without `--gpgdir`.
3. Siblings: `archlinux/PKGBUILD-keyring.install` calls `pacman-key -l` and `--populate qubesos-vm` without `--gpgdir`. No other
   `--gpgdir` in the repository.
4. Places this patch will change: `archlinux/PKGBUILD.install`, `post_upgrade()`: the `pacman-key` line(s) and the comment line above.

## Options

A. Drop `--gpgdir "$gnupg"` from the three `pacman-key` calls. Keep `gnupg=/etc/pacman.d/gnupg` only for what is about that path:
   the ramfs test, the bind mount that shows the key file, and the keygrip-to-fingerprint lookup in the keyring the file belongs to.
   Fix the comment "Sign them with a master key that exists only in the ramfs first", which is no longer true with a moved GPGDir
   ("another master key"), and say "the keyring pacman uses" in the commit message. Diff: the two `if` lines become one; 27 -> 26
   insertions.
B. Take the directory from pacman's configuration for every step (`gnupg=$(pacman-conf GPGDir)`) and drop `--gpgdir`. With a moved
   GPGDir, the ramfs test then looks at the new directory, which has no ramfs, so nothing is repaired and a copied keyring keeps
   trusting the key. Doesn't do what marmarek asks.
C. Keep `--gpgdir` and explain. No case needs it: the default GPGDir gives the same directory, and a moved one is exactly where the
   head is wrong.

Trade-offs of A: with a moved GPGDir whose keyring has no secret key, `pacman-key --init` creates the new master key in that
directory, on disk unless the user mounted a ramfs there; that is what any `pacman-key --init` does in their layout, and it is still
better than trusting a key everyone has. With a keyring set up from scratch at the new path (it never had the published key),
`--delete` fails, the scriptlet prints its failure line on each upgrade and leaves the key file; pacman doesn't trust the key there.
Not handled with a new branch (C3.2, C6.3); noted on the proof page.

Maintainers' preference: A. It is marmarek's own pattern in `populate_keyring()` (fixed-path ramfs test, `pacman-key` without
`--gpgdir`), and his comment asks for exactly the keyring pacman uses.

## Tests and proof

- No committed test: the repository has no harness for the Arch scriptlets (guide: tests are `qubesagent/test_*.py`); the earlier
  revision was replaced for carrying 700 lines of such machinery. The branch stays one commit, so "tests in their own commit"
  holds trivially. CI's `./run-tests` and shellcheck line run on main and on the commit.
- Live on perf3bm (bare-metal Qubes OS 4.3.2, KSM off): the host's `archlinux` template was already changed on 12 Dec by our old
  four-file head (qubes-vm-core 4.4.2-99.2, published key gone), so the root image of the published template
  archlinux 4.3.0-202608190001 is imported into a throwaway template, and every arm starts from a fresh clone of it.
- Packages built with makepkg from v4.3.48: the old head (pkgrel 5, kept from 15 Dec) and v4.3.48 plus the revision (pkgrel 6).
- Arms: (1) revision, default GPGDir: published key trusted and the test package installed before; after the upgrade the key is
  gone from pacman's keyring and the package is refused; again after a second upgrade, a restart and in an app qube. (2) GPGDir
  moved to `/var/lib/pacman-gnupg/` (keyring copied, GPGDir set in pacman.conf), old head: pacman keeps trusting the key.
  (3) the same with the revision: refused. (4) normal use on the repaired templates: `pacman -Syu` and `pacman -S` of an Arch and a
  Qubes package verify. The host's qubes have no network, so dom0 serves the real repositories' databases and packages from a
  local mirror fetched at test time. A plain `pacman -Syu` on R4.3 stops on QubesOS/qubes-issues#11425 (qubes-vm-gui needs the old
  X server ABI) before any download; the full upgrade keeps those packages back with `--ignore` and says so.

## Texts

- Reply in marmarek's thread (in_reply_to 4989163700), one or two sentences: yes, why it was there, what changed.
- PR body: only the "On upgrade" sentences, the limitation sentence (custom GPGDir now handled), the testing fold and trace folds,
  and the disclosure sentence.

## Decision

After the plan round (REV-712-MARMAREK-PLAN round 1, GPT 6.3 Astra, blocking 3; answers in round-1/RESPONSES.md) and the
container cases on four trees (`evidence/gpgdir-cases-run2-A-vs-Aprime.txt` in the lane folder): option A', a narrowed A. Drop `--gpgdir` from the three
`pacman-key` calls and look the fingerprint up in the keyring `pacman-conf GPGDir` names; keep /etc/pacman.d/gnupg for the ramfs
test and the bind mount, which are about this package's fstab line. A alone still missed a keyring whose files were moved (case 3)
and printed its failure line on every upgrade for a keyring set up from scratch (case 4). The top comment says "in the keyring
pacman uses", the inner one "Sign them with another master key first." Commit 2c5f5e64, tree 04baea47, 1 file, 27 insertions.
