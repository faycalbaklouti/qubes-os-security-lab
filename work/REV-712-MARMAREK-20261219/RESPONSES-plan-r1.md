# REV-712-MARMAREK-PLAN round 1 (plan): answers

Author of the plan and of these answers: Claude Opus 5.5 (this lane). Critic: GPT 6.3 Astra, blocking, 3 points. Shortstat
before the round: posted head 4545eea0, 1 file, 27 insertions. After: 2c5f5e64, 1 file, 27 insertions (the two `pacman-key`
lines became one, the top comment gained one line). Evidence for every answer: `evidence/gpgdir-cases-run2-A-vs-Aprime.txt` in the lane folder (container,
pacman 7.1.0, gnupg 2.4.9, a keyring made the way the template builder makes it, four trees: main df0029e4 as the base and the
reverted arm, the posted head, A, and A'), and the CI logs `evidence/ci-logs/` in the lane folder.

## BLOCKING 1: A still looks the fingerprint up in the old keyring

Accepted, fixed in the owner. The failure reproduces with A: case 3 (keyring files moved to the new GPGDir, private-keys-v1.d left
behind because it is the ramfs mount point) gives "published key present, validity u" in pacman's keyring after the upgrade and the
signed package installs. So the lookup now reads pacman's keyring too: `gpg --homedir "$(pacman-conf GPGDir)"` (A'). With A' every
read and write of the keyring follows pacman.conf, and only the ramfs test and the bind mount stay on /etc/pacman.d/gnupg, where
this package's fstab line mounts the ramfs. Results, package signed with the published key, `LocalFileSigLevel = Required`:

| case | main (base, reverted) | posted head | A | A' (chosen) |
|---|---|---|---|---|
| 1 default GPGDir | installed | refused | refused | refused |
| 2 keyring copied to a new GPGDir | installed | installed | refused | refused |
| 3 keyring files moved to a new GPGDir | installed | installed | installed | refused |
| 4 new keyring set up at the new GPGDir | refused | refused | refused, failure line on every upgrade | refused, skipped silently |

A keyring directory moved as a whole (`mv`) takes the key file with it, out from under the ramfs; no version detects that, as no
version detects a key file deleted by hand. That stays a stated limit, without a new branch (C3.2): telling the published key from
the user's own master key there needs the list of published fingerprints, which the 14 Dec plan round rejected.

## BLOCKING 2: a new private key on disk in a moved keyring

Rejected as a blocker, with the trade-off stated in the proof and in the PR text. Evidence:
- marmarek asks for exactly this: "adjust keyring that pacman will use, regardless of its location" (review comment 4989163700).
- His own `populate_keyring()` (qubes-meta-packages 96abff3) tests the ramfs at the fixed path and then runs `pacman-key --init`
  without `--gpgdir`, so on the same moved layout it creates the master key in the moved directory on disk too.
- The fstab line protects only /etc/pacman.d/gnupg/private-keys-v1.d. In a moved layout every `pacman-key --init` or `--lsign-key`
  the user runs writes there; the user chose that layout.
- The alternative leaves pacman trusting a key whose secret part is in a public package. After the repair pacman trusts a key only
  this template and the qubes based on it can read. Container case 2 shows where it lands: "secret keys on disk 1 (not a mount)" in
  the moved keyring. The live moved-GPGDir arm records the same.

## BLOCKING 3: the proof doesn't cover the proposed tree

Accepted for the part that can run, explained for the rest.
- Container three arms on the current main df0029e4: main (which is also the reverted arm) keeps the key trusted and installs the
  signed package in cases 1-3 (in case 4 the fresh keyring never had the key, so it is refused there too); the revision removes it
  in cases 1-3. (Corrected after round 2; this sentence first said "in all four cases".)
- CI's test job and shellcheck line pass on main df0029e4 (39 tests), the base 573c5c05 (35) and the revision 2c5f5e64 (35);
  shellcheck 0.11.0 clean over 113 files each.
- Live: main's qubes-vm-core 4.4.2 requires `qubes-vm-qrexec>=4.4.0` (main `archlinux/PKGBUILD.in:83`) and the R4.3 repositories
  have 4.3.x, so it can't be installed on a Qubes OS 4.3 template without overriding dependencies. `archlinux/PKGBUILD.install` is
  byte-identical on v4.3.48, on the base and on main (sha256 96d7bb2b...), so the v4.3.48 package plus this commit ships exactly
  the file of main plus this commit; each live arm prints the sha256 of the installed scriptlet. The v4.3.48 package without the
  commit is the base arm.

## NON-BLOCKING

- Ownership and scope: agreed. The repair stays in `post_upgrade()`, the three operations use pacman-key's own config lookup, the
  fixed mount discovery and the error lines are unchanged, one amended commit.
- Repeated failures on an independently initialized keyring: tested (case 4). With A' the key isn't in pacman's keyring, the lookup
  finds no fingerprint and the loop skips the file, as it already did for a key file without a public key; no error is dropped.
- Test scope: kept (fresh clones, second upgrade, restart, app qube, local mirror, real packages, CI). The texts will say "the upgrade
  excluding the packages held back by QubesOS/qubes-issues#11425".
- Comment and limitation: the comment says "Sign them with another master key first." under "The keys of the installed keyrings are
  signed with that key.", which names what signs and why it comes first; the suggested sentence drops the second key. The PR text
  will say the repair updates the keyring pacman.conf selects, and keeps one limit sentence: it finds the key only by its file below
  the ramfs.
- Reply and body: reply in the review thread (in_reply_to 4989163700) with the parenthesised disclosure. The body changes only where
  the revision changes it, as the lane brief asks (the parts a maintainer already read stay); the bold testing spoiler, plain trace
  folds, issue line and disclosure keep their places.

## Decision

A': drop `--gpgdir` from the three `pacman-key` calls and look the fingerprint up in the keyring `pacman-conf GPGDir` names; keep
/etc/pacman.d/gnupg for the ramfs test and the bind mount. Recorded at the end of PLAN.md.
