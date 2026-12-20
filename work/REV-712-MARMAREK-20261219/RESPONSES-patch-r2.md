# REV-712-MARMAREK-PLAN round 2 (patch): answers

Author of the code, the commit message and these answers: Claude Opus 5.5 (this lane). Critic: GPT 6.3 Astra, blocking, 2 points.
Shortstat before the round: 2c5f5e64, 1 file, 27 insertions. After: 1fc4c3eb, 1 file, 27 insertions; the tree is unchanged
(04baea47), only the second paragraph of the commit message changed.

## BLOCKING 1: the replacement master key can land on disk with a moved GPGDir

Rejected, for the second time, with the trade-off made visible to the maintainer instead of decided for him:
- The ramfs line is this package's and covers one path, /etc/pacman.d/gnupg/private-keys-v1.d (PKGBUILD.in:116-119). A user who
  points GPGDir elsewhere has moved pacman's secrets off it: every `pacman-key --init` or `--lsign-key` they run there writes to disk.
- marmarek asked for the keyring pacman uses "regardless of its location" (4989163700). Keeping the secret in RAM for a moved keyring
  needs either a second ramfs mount over the user's own private-keys-v1.d during the upgrade (new machinery in the scriptlet for a
  layout no published template has, C3.2, and it hides the user's own secret keys while it runs), or skipping such keyrings, which
  leaves pacman trusting a key whose secret part is in a public package. Both are worse than a master key that only this template
  and the qubes based on it can read.
- marmarek's own `populate_keyring()` (qubes-meta-packages 96abff3) tests the ramfs at the fixed path and runs `pacman-key --init`
  without `--gpgdir`, so it already writes the master key to disk on the same moved layout.
- So the commit message now says it ("With the default GPGDir, the new master key exists only in the ramfs."), the PR text says it
  in the sentence about the master key, and the live moved-GPGDir arm records where the key lands. If marmarek prefers to skip such
  keyrings, that is a one-line change he can ask for.

## BLOCKING 2: installed-package proof for this tree

Accepted; it was planned after this round and runs now. Live on bare-metal Qubes OS 4.3.2 (KSM off), each arm a fresh clone of a
template made from the root image of the published archlinux 4.3.0-202608190001 package (signature checked with the 4.3
community-templates key): the base package 4.3.48-1 (also the reverted arm), the posted head 4.3.48-5, and this commit 4.3.48-6,
whose `.INSTALL` sha256 93872527... equals `archlinux/PKGBUILD.install` of 1fc4c3eb (and of v4.3.48 plus the commit). Arms: default
GPGDir with a second upgrade, a restart and an app qube; a key added by hand; GPGDir moved, posted head and this commit; normal use
(the upgrade excluding the packages held back by QubesOS/qubes-issues#11425, and installs of an Arch and a Qubes package). Failure and
retry of signing is the container case with a stand-in `pacman-key` that fails `--populate`, run on this tree with the keyring of the
published template, together with the other ten cases of the proof page.

## NON-BLOCKING

- Keep the repair in `post_upgrade()`, one amended commit, no packaging or version change: as is.
- Fixed-path discovery, keygrip match and empty-match skip kept; the proof page states that a key file moved or deleted by hand
  isn't found: as planned.
- `rm` before the success line (line 422 runs even if 421 fails): out of scope. The line is unchanged from the reviewed head and not
  part of the question; `rm -f` of a root-owned file fails only on a read-only or immutable directory, and no template has the key
  file in one (the builder fix makes new images without the file). Recorded in the lane's tracker notes.
- The old default keyring keeps trusting the key after a repair with a moved GPGDir: accepted as a stated limit on the proof page
  (moving GPGDir back would trust it again, and the file is gone, so the repair wouldn't run again). Not expanded to inactive keyrings.
- Round-1 answer "main installs the package in all four cases": corrected to cases 1-3 (in case 4 the fresh keyring never had the key).
  The round-1 file carries the correction.
- Commit message paragraph 1 ("Templates built since January 2021"): kept. It is the posted text a maintainer has read, the subject
  says `archlinux:`, and the revision doesn't change it.
- Commit message paragraph 2 (S6): fixed, one proposition per sentence: sign, then delete from the keyring pacman uses, then where the
  new master key lives. `style-check --kind commit-msg`: 0 failures, 0 warnings.
- Subject, issue line, no verification or disclosure in the message: kept.
