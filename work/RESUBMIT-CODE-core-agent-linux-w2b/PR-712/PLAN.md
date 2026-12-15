# Plan: revision of QubesOS/qubes-core-agent-linux#712

(Version after the plan round. The version the critics read is in the council record, round 1, inputs.)

## Problem

An attacker who controls an update mirror can supply packages that the community Arch Linux templates accept. The
published template contains the secret part of the pacman master key, on the root volume below the ramfs mounted
on `/etc/pacman.d/gnupg/private-keys-v1.d`, and the keyring of the template trusts that key ultimately. The same
file is readable in every qube based on the template, which is what the ramfs is there to prevent (marmarek,
https://github.com/QubesOS/qubes-issues/issues/11196#issuecomment-7497346723). Builds since January 2021 are
affected (qubes-builder-archlinux f077e5e). QubesOS/qubes-builder-archlinux#83 fixes new builds. Installed
templates, their clones and standalones keep the key until it is removed (QubesOS/qubes-issues#11350, labelled
`security` and `P: major`; marmarek: "community templates are not covered by security support ... But (if correct)
this definitely want fixing.", https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7585578905).

The posted head is +740 -1: a 719-line program, an ALPM hook and a changed mount option.

## Owner

The state is the pacman keyring of an installed system: the key file on the root volume and the keyring that
trusts the key. qubes-vm-core owns the ramfs line that is meant to keep the key off the disk
(archlinux/PKGBUILD.in lines 116-119). Its scriptlet archlinux/PKGBUILD.install is where one-time repairs of an
installed system are made, inline, a few lines each (lines 76-110; 09e3dd35 by marmarek is the latest). It is
installed in every Arch qube. The keyring package of this repository, qubes-vm-keyring, is obsolete: qubes-vm-repo
in qubes-meta-packages replaced it, and its scriptlet has the maintainers' own code for this keyring,
`populate_keyring()`: test for a ramfs with `df --output=fstype`, then `pacman-key --init` and
`pacman-key --populate`.

## Options

- A. Reset: when a key file is found below the ramfs, delete it, delete `pubring.gpg` and `trustdb.gpg`, then
  `pacman-key --init` and `--populate`.
- B, narrowed. When a key file is found below the ramfs, delete the key with that keygrip from the keyring and
  delete the file, then `pacman-key --init` and `--populate` so the keys of the installed keyrings get a local
  signature again. Nothing else in the keyring changes.
- C. The posted design: a separate program with the list of the eight published fingerprints, re-signing of what
  the key had signed, backup and rollback, a hook that wipes the new key, fstab edits.
- D. No code here: the manual commands on the issue, or the Qubes updater.

## Trade-offs

- A: the shortest. It also removes every key the user added by hand and the local signatures on them. Their
  repositories stop working until the keys are added again.
- B, narrowed: one gpg listing to find the key that belongs to the file. Keys the user added in the running
  template stay valid, because the user's own master key signed them (the published secret key is hidden in a
  running template). gpg removes the ownertrust entry together with the key.
- C: the list covers eight published builds and other builds depend on the key file anyway; the hook and the fstab
  changes go beyond the leak.
- D: users who don't read the issue stay exposed.
- A and B alike: a system whose key file was already deleted by hand, with the keyring left as it was, isn't
  detected. If `pacman-key --init` or `--populate` fails, pacman refuses packages until both are run by hand; the
  scriptlet prints them.

## Recommendation: B, narrowed

This is my reading, not a maintainer's statement. Container runs of both designs on the keyring of the published
build decided it (logs/container-prototype-A-reset.txt, logs/container-prototype-B-targeted.txt): A deletes a
hand-added key and pacman then refuses a package signed with it, B keeps it valid.

- A changes behaviour beyond the bug (C3.3) and can break `pacman -Syu` for users with a hand-added repository
  key. The guide lists "every setup keeps working" first among the review asks that cost PRs their merge
  (section 7, #671), and marmarek names "may break updates completely" as the risk of touching this keyring
  (https://github.com/QubesOS/qubes-issues/issues/11196#issuecomment-7545645624).
- The maintainers' scriptlet for this keyring adds to it and never empties it
  (https://github.com/QubesOS/qubes-meta-packages/blob/main/archlinux/PKGBUILD-repo.install#L51-L66). The repair
  uses its ramfs test and the same two pacman-key calls.
- The fingerprint is read the way the maintainers read one elsewhere: `grep ^fpr: | cut -d : -f 10`
  (qubes-meta-packages archlinux/PKGBUILD.in line 67).
- No separate program, list or hook (the guide, section 7, on our #703).

## Left out on purpose

- Wiping the new master key after the transaction. A running template keeps its master key in the ramfs today
  ("Archlinux's keyring signing key is intentionally not persistent in qubes templates", marmarek, link above).
- `mode=000` for the ramfs line, and mode 0000 with the immutable flag on the directory below it. That is the
  fail-safe of the builder for new images (#83). A repaired template keeps a normal, empty directory there and
  relies on `/etc/fstab` mounting the ramfs, as it did before.
- The list of the eight published fingerprints, custom `GPGDir`, keyboxd, legacy `secring.gpg`, tmpfs mounts.
- The first install (`post_install`), which is the template build.
- Revocation certificates and backup files of the keyring: they carry no trust.

## Must keep working (each checked live unless it says container)

1. After the upgrade and a restart, pacman in the template refuses a test package signed with the published key
   (repository with `SigLevel = Required`) and installs Arch and Qubes packages; `pacman -Syu` from the mirrors
   works.
2. A qube based on the template behaves the same.
3. A key the user added by hand stays valid.
4. A system without a key file below the ramfs (new build, or already repaired): the upgrade changes nothing in
   the keyring. Container: also with mode 0000, the immutable flag and a README.
5. Without the ramfs, or with a tmpfs in its place, nothing is generated on disk (container).
6. `pacman-key --populate` of the keyring packages works after the repair, and a transaction that upgrades
   archlinux-keyring together with qubes-vm-core ends with a working keyring.
7. The new secret key is gone after shutdown and no key file is on the root volume.

## Verification plan

`./run-tests` and CI's shellcheck line on main and on the commit. The container cases on the unpacked published
template, run on the scriptlet of the commit. Arch packages built with `makepkg` from v4.3.48 (control) and from
v4.3.48 plus the commit; PKGBUILD.install is identical on v4.3.48, release4.3 and main, and the package is also
built from main plus the commit. On Qubes OS 4.3.2 with the published `qubes-template-archlinux-4.3.0-202608190001`:
the control package, the patched package, and the control package again on a fresh copy of the template. Each time
the key file below the ramfs, the published key in the keyring, and pacman's decision on the test package are
recorded, then the list above. `git diff --shortstat` against main is recorded for the posted head and for the
commit.

## Text

- Commit message: `archlinux:` prefix, lowercase imperative summary within 63 characters. The body says what the
  templates carry and what the upgrade now does. A bare `QubesOS/qubes-issues#11350` line comes last, because the
  issue also needs the builder fix.
- FACTS.md for the prose step: the security grounds in the form the judge already posted, the symptom, one
  example (pacman's decision on the test package in the three arms), the full traces for folds, the proof link,
  the limits (a key file deleted by hand; the directory stays mutable; the first upgrade must happen while the
  ramfs is mounted). Everything the posted text says about the old head is dropped.

## Decision record

- Round 1 (plan), 14 Dec: blocking, 10 points. Gemini 4 Carbon: ready after non-blocking changes, option A.
  Gemini 4 Neon: blocks, option A with conditions. GPT 6.3 Astra: blocks, narrowed B. Claude Opus 5.5: empty
  answer, not done.
- Decided: the narrowed B. The plan the critics read said that hand-added keys need a new signature under B too;
  the container runs showed that this is wrong for keys added in a running template, and that B needs a few lines,
  not most of the posted program. The conditions of Neon and Carbon on detection, order, failure handling and
  verification are taken over. Every point is answered in round-1/RESPONSES.md.
- Round 2 (patch, commit 88d5a439), 14 Dec: incomplete. Claude Opus 5.5 blocked on two points (a failed re-sign
  after the deletion breaks updates; no live run yet); GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon returned
  empty answers.
- Decided after round 2 (Claude Fable 5.2, commit ca6cb7d9): sign the keys of the installed keyrings with a
  ramfs-only master key first, and delete the old key and its file only when that worked; on failure nothing is
  deleted and the next upgrade tries again. This follows marmarek's warning that a failure here "may break updates
  completely". The live runs were made. Every point is answered in round-2/RESPONSES.md.
- Round 3 (patch, commit ca6cb7d9), 14 Dec: blocking, 4 points. Decided (Claude Opus 5.5 during a provider
  fallback, commit a365a8e0): delete the key through `pacman-key --delete`, which updates the trust database, after
  Gemini 4 Neon showed the stale trust database in container case 10; live arms on the new package. Answers in
  round-3/RESPONSES.md.
- Round 4 (patch, commit a365a8e0), 15 Dec: blocking, 3 points (GPT 6.3 Astra); Gemini 4 Neon ready after
  non-blocking changes. Decided (Claude Opus 5.5 under the writer rule of 15 Dec, commit d2ff8498): the two
  messages claim only what was shown, `--no-permission-warning` is back, the success line goes to stdout; no new
  branch for a failed `--delete`, the tested lookup and the unchecked `rm -f` stay. Container cases on the R4.2
  keyring too. Answers in round-4/RESPONSES.md.
- Round 5 (arbiter, patch, commit d2ff8498), 15 Dec: clean. GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon side
  with the author on the three open points, with the file's own code as evidence. The tree stays. Answers in
  round-5/RESPONSES.md. Next: the shape round on tree a65edfa3.
