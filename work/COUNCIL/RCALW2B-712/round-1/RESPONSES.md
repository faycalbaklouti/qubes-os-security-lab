# RCALW2B-712 round 1 (plan): answers

Author of the answers: Claude Fable 5.2, 14 Dec 2026. Result of the round: blocking, 10 points (GPT 6.3 Astra 6,
Gemini 4 Neon 4; Gemini 4 Carbon: ready after the non-blocking changes; Claude Opus 5.5 returned nothing and counts
as not done). Neon and Carbon chose option A (reset the keyring), GPT chose a narrowed B (remove only the published
key). No code existed in this round, so there is no shortstat to compare.

## What was checked after the round, and what it changed

- The unpacked root images of all eight published builds (R4.2 202309141139, 202403061411, 202403302353; R4.3
  202501201153, 202507090759, 202603132335, 202608190001; devel 202610291037): each has `qubes-vm-repo` installed
  with a non-empty `/usr/share/pacman/keyrings/qubesos-vm.gpg` and one entry in `qubesos-vm-trusted`, the ramfs
  line in `/etc/fstab`, no `GPGDir` in `pacman.conf`, and exactly one key file in `private-keys-v1.d`.
- Two throwaway prototypes, A and narrowed B, ran through the same eight container cases on the keyring of build
  202608190001 (`logs/container-prototype-A-reset.txt`, `logs/container-prototype-B-targeted.txt`,
  `logs/prototypes.sh`; container tier). Both remove the published key, refuse a signature made with it, and
  leave pacman able to verify a real Arch package and a real Qubes package. They differ in case 6: a user created
  a master key in the running template and added a key by hand, as a running template requires, since the
  published secret key is hidden there. A deletes that key, and a package signed with it is refused afterwards.
  Narrowed B keeps it valid, because its local signature comes from the user's own master key, not from the
  published one.

So one sentence of my plan was wrong: "hand-added keys ... local signatures came from the leaked key, so they need
a new signature either way". That holds only for the keys signed during the template build. It was the main
argument against B, and two critics chose A with it in front of them. The prototype also showed that B needs one
listing and three lines, not "most of the posted program": gpg clears the ownertrust entry itself when the key is
deleted. **The decision therefore moved to the narrowed B, as GPT proposed.** A would change behaviour beyond the
bug (C3.3) for users with a hand-added repository key: their next `pacman -Syu` would fail until they add the key
again. The maintainers' own scriptlet for this keyring, `populate_keyring()` in qubes-meta-packages, adds to the
keyring and never empties it, and marmarek's worry on QubesOS/qubes-issues#11196 is a change that "may break
updates completely".

## GPT 6.3 Astra

- BLOCKING 1, a system where the key file was removed but the trust kept is not detected: **rejected.** Every
  published build ships the file, so its presence is how an affected system looks. A system that lost only the
  file was edited by hand by someone who knew about the issue. Catching it needs the list of published
  fingerprints, which is issue-shaped code that has to grow with every build made before the builder fix lands.
  It is named as a limit in the facts. Carbon accepts the same limit.
- BLOCKING 2, A destroys unrelated trust: **accepted, the design is now the narrowed B.** Only the key whose
  secret part lies on the root volume is deleted from the keyring; gpg removes its ownertrust with it. Other keys
  and their signatures stay. Nothing is re-signed on the user's behalf except what `pacman-key --populate` signs
  for the installed keyrings.
- BLOCKING 3, the order makes a failure destructive: **accepted in the new design.** For each key file: the public
  key is deleted first, and the file only if that worked, so a failure leaves the file as the signal for the next
  upgrade. `pacman-key --init` and `--populate` run afterwards and are chained; if they fail, the scriptlet prints
  the two commands. There is no backup and no rollback: restoring the old state would restore the trust.
- BLOCKING 4, the check doesn't establish which keyring is active: **accepted for the part that needs no branch.**
  Every gpg and pacman-key call names `/etc/pacman.d/gnupg`, the directory that was checked. No diagnostic for
  other layouts: none of the eight builds sets `GPGDir`, and a system without the ramfs is left alone because a
  new master key must not be generated on disk.
- BLOCKING 5, the preference for A cites withdrawn advice: **accepted.** The Arch maintainer's comment is no longer
  cited, and the plan calls the choice my recommendation.
- BLOCKING 6, the verification misses the package acceptance test: **accepted.** In every arm pacman is asked to
  install the same test package, signed with the published key, from a repository with `SigLevel = Required`:
  in the template after a restart and in an app qube. Also: Arch and Qubes packages still install, a normal
  mirror update, a template with a live ramfs key and a hand-added key, a second upgrade, and the container
  cases.
- NON-BLOCKING, keep it in `post_upgrade()` of qubes-vm-core and avoid a single-caller helper: accepted, the
  repair is inline in `post_upgrade()`.
- NON-BLOCKING, bind mount is right; follow the scriptlet's error style: agreed.
- NON-BLOCKING, omissions are right; verify that the new secret disappears at shutdown and none reaches the disk:
  added to the live checks.
- NON-BLOCKING, the comparison with C: wording fixed.
- NON-BLOCKING, run the CI commands on base and revision; check against main separately: accepted. The Arch
  package is also built from main plus the commit. A reusable test in qubes-core-admin's `vm_update.py` would be
  a new submission to another repository and is not planned.
- NON-BLOCKING, six prose points: the plan's Problem paragraph is rewritten with the attacker first;
  "standalones" and "mapping keygrips to fingerprints" are used; the claims the operations don't support are
  gone; the transaction item has its pass condition; authorship is kept to the decision record.

## Gemini 4 Neon

- BLOCKING 1, mount check, bind-mount safety and cleanup: **accepted, except one check.** The filesystem type is
  tested the way `populate_keyring()` does it (`df --output=fstype ... = ramfs`), which is false for a tmpfs and
  for an unmounted directory (container cases 1 and 2). A failed bind mount removes the temporary directory and
  ends the repair; mount prints its own error. Only `*.key` files count, so a README never triggers it (case 7).
  The bind mount is gone before pacman-key runs. Not added: a test that the bound `private-keys-v1.d` is not
  itself a mount point. A non-recursive bind mount never carries the mounts below it; the cases show the key file
  through the bind mount while the ramfs view is empty.
- BLOCKING 2, failure handling and order without `set -e`: **accepted.** See GPT 3. Nothing ends
  `post_upgrade()` early.
- BLOCKING 3, the cited comment is withdrawn and the owner note is wrong: **accepted.** See GPT 5. The owner
  section now says that qubes-vm-keyring is obsolete and replaced by qubes-vm-repo in qubes-meta-packages, and why
  the repair still belongs to qubes-vm-core: it owns the ramfs line and the one-time upgrade repairs, and it is
  installed in every Arch qube.
- BLOCKING 4, verification gaps: **accepted.** `./run-tests` and shellcheck on main and on the commit; template
  shut down and started again before the template and an app qube are checked; a clean system with mode 0000, the
  immutable flag and a README (case 7); a tmpfs instead of the ramfs (case 2); archlinux-keyring's `--populate`
  before and after the repair (case 8), and the order pacman picks in a real `pacman -Syu`. A failing bind mount
  is the case without the privilege to mount; it is run in the container.
- NON-BLOCKING, stop the GnuPG daemons, remove backups and revocation files, add guards: not added. The cases run
  with a gpg-agent already started for the keyring (case 6) and pass without `gpgconf --kill`. Backup files and
  the revocation certificate carry no trust. `df` on a missing directory doesn't print ramfs, and pacman-key is
  part of pacman.
- NON-BLOCKING, add the cross-qube attacker to the problem: added in one sentence, with marmarek's comment.
- NON-BLOCKING, state the trade-off of leaving out mode 0000 and the immutable flag: added.
- NON-BLOCKING, shell style and commit mechanics: accepted. `[` and `=`, no shellcheck disable, subject
  `archlinux: ...`, a bare `QubesOS/qubes-issues#11350` line because the issue also needs the builder fix.
- NON-BLOCKING, prose: see GPT's last point.

## Gemini 4 Carbon

- NON-BLOCKING, owner and precedent: accepted, see Neon 3. The repair is inline in `post_upgrade()`.
- NON-BLOCKING, exact detection: accepted, see Neon 1.
- NON-BLOCKING, order, leftovers, cleanup: see GPT 3 and Neon's first non-blocking point. No EXIT trap.
- NON-BLOCKING, non-fatal failures, stderr, POSIX tests: accepted.
- NON-BLOCKING, the five omissions: kept out.
- NON-BLOCKING, `./run-tests` and a build from main: accepted.
- NON-BLOCKING, commit message and PR text: added as the "Text" section of the plan.
- NON-BLOCKING, prose: see GPT's last point.
- CHOICE A: not followed, for the reason at the top. The reasons Carbon gives for A (small, inline, no list of
  fingerprints, no re-signing of everything, one repair and never again) hold for the narrowed B as well.

## Claude Opus 5.5

Returned an empty answer; counted as not done. Gemini 4 Carbon ran as the spare.

## Decision

The narrowed B, inline in `post_upgrade()`: delete the key whose secret part is on the root volume from the
keyring and from the disk, then `pacman-key --init` and `--populate`. Recorded at the end of PLAN.md.
