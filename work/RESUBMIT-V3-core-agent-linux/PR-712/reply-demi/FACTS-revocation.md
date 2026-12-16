# #712: should the repair also import a revocation for the published keys?

DemiMarie, QubesOS/qubes-core-agent-linux#712, issue comment 7776308040 (16 Dec 2026 15:34 UTC), verbatim:
"Should this also import a revocation for the published keys?"

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux, 16 Dec 2026) from the PR head, pacman 7.1.0 and
gnupg sources and one container run. The PR head on GitHub is 4545eea0; its diff is the same as our b073a3fa
(tree a65edfa3), and the scriptlet's sha256 is 28ab56af..., the file the live arms installed.

## 1. What the PR does to the published key today

- `post_upgrade()` in `archlinux/PKGBUILD.install` (head, lines 404-430): for each key file below the ramfs, run
  `pacman-key --init` and `--populate` (the installed keyrings' keys get a local signature from a master key that
  exists only in the ramfs), then `pacman-key --delete <fpr>` and `rm` of the key file. Source: the PR diff.
- `pacman-key --delete` runs `gpg --delete-key` (pacman-key.sh.in v7.1.0, `delete_keys()`, line 390).
- `gpg --delete-key` on a public key also clears its ownertrust: gnupg `g10/delkey.c`, STABLE-BRANCH-2-4, line 319
  (`clear_ownertrusts (ctrl, pk)`), master line 327.
- Observed: after the repair the published key is not in the keyring and has no ownertrust entry (proof page
  `logs/container/cases-on-this-commit.txt`, cases 3, 5, 6, 9, 11: "published key in the keyring: no; its ownertrust
  entry: 0"; and `reimport-after-repair.txt` step 2 below).

## 2. How pacman-key handles revoked keys

- `pacman-key --populate [keyring...]` imports `/usr/share/pacman/keyrings/<keyring>.gpg` (v7.1.0 line 318), lsigns the
  keys listed in `<keyring>-trusted` and imports their ownertrust, and for each key ID listed in `<keyring>-revoked`
  runs `gpg --edit-key <id>` with `disable` (lines 343-378). The edit is silenced (`2>/dev/null`), so a listed key that
  is not in the keyring is skipped without effect.
- pacman-key(8), "Providing a Keyring for Import": the `foo-revoked` file lists "revoked key IDs for that keyring"; a
  listed key "will be disabled in the keyring and no longer treated as valid".
- So a `-revoked` list disables a key that is in the keyring. It does not stop a later import, and it needs a
  `<keyring>.gpg` next to it (populate exits when that file is missing, v7.1.0 lines 299-310).
- The published keys are the template's own pacman master keys ("Pacman Keyring Master Key <pacman@localhost>"),
  made by `pacman-key --init` when each template image was built. They are in no shipped keyring file, so
  `--populate` never imports them again (proof page, case 8: `--populate archlinux` after the repair, key still absent;
  step 5 below).
- Each template build has its own master key, so a shipped `-revoked` list or a set of revocation certificates would
  need the fingerprint of every published build since January 2021. The PR instead finds the key from the key file
  that is on the root volume of the template being repaired.

## 3. Could a revocation certificate be made and shipped?

- Yes, anyone can make one, because the secret keys are public. gpg 2.4 also writes one to
  `openpgp-revocs.d/<fpr>.rev` when `pacman-key --init` generates the key (observed in the container run, step 3).
- But gpg applies a revocation certificate only to a key that is in the keyring. After the repair it is refused:
  `gpg: key F00FF52661126B2C: no public key - can't apply revocation certificate` (step 3). Shipping one would mean
  keeping the published key in the keyring, revoked, instead of deleting it.
- Revoking the master key while the repair has not yet re-signed the keyrings would also drop the validity of every
  Arch and Qubes key, since those keys are valid only through that key's local signatures. The PR deletes it only
  after the re-signing succeeded, so updates keep working when signing fails.

## 4. What happens if the published key comes back after the repair

Container run (`reimport-after-repair.txt`, archlinux:latest, pacman 7.1.0, gnupg 2.4.9, scriptlet at the PR head).
The keyring is made the way the builder makes it: `pacman-key --init` and `--populate archlinux` on disk, then the
ramfs over `private-keys-v1.d`. A real tzdata package is signed with the published key; pacman installs it with
`LocalFileSigLevel = Required` (default TrustedOnly). Ran three times, same results.

| Step | Published key | Validity / ownertrust | pacman -U of the package signed with it |
|---|---|---|---|
| 1. before the repair | present | u / 1 | installed |
| 2. after the repair | absent | - / 0 | refused: "required key missing from keyring" |
| 3. revocation certificate imported | absent | - / 0 | (import refused: "no public key") |
| 4. public key imported again (`pacman-key --add`) | present | - / 0 | refused: "invalid or corrupted package (PGP signature)" |
| 5. `pacman-key --populate` after that | present | - / 0 | refused |
| 6. `pacman-key --init` after that | present | - / 0 | refused |

- pacman.conf(5) v7.1.0 line 347: TrustedOnly (the default) requires a key "in the keyring and fully trusted". A
  re-imported published key has no ownertrust and no signature from a trusted key, so it is never fully trusted.
- Side observation, not part of the answer: `pacman-key --verify` 7.1.0 exits 0 for that untrusted key (steps 4-6). Its
  trust check reads `PIPESTATUS[1]` after an `[[ ]]` test has already reset it (v7.1.0 lines 591-603). pacman itself
  refuses the package, so this doesn't change the answer. Tracker note only.

## 5. Decision (corrected 16 Dec after plan round 2)

Under pacman's default TrustedOnly policy, which every repository of the template uses (section 6), a revocation
adds no protection beyond the PR. The repair deletes the key and gpg clears its ownertrust with it. A copy that comes
back later, from a keyserver, WKD or a user, has no ownertrust and no signature from a trusted key, so its validity
is not full, and pacman refuses its signatures (container, section 4). A revocation certificate can't be applied to a
deleted key, and a `-revoked` list only disables keys still in the keyring.

The two other designs are different things and cost different things:
- B, revoke instead of delete: the repair already knows the template's own key, so this needs no fingerprint list.
  It needs the revocation made (the old secret key is still on the root volume below the ramfs) or taken from
  `openpgp-revocs.d`, imported only after the re-signing succeeded, and checked; the revoked public key stays in
  the keyring. Its gain is under TrustAll only (section 6).
- C, ship revocations or entries in the repository's existing `archlinux/PKGBUILD-keyring-revoked` (installed as
  `/usr/share/pacman/keyrings/qubesos-vm-revoked`, today one fingerprint): needs every published build's
  fingerprint since January 2021, and a `-revoked` entry does nothing for a key that is no longer in the keyring.

No code change; no revision item. B is the alternative if the maintainers want the key kept as revoked.

Evidence tier: source reading plus a container run with a keyring made the builder's way, not the published
template's own keyring (its extract on the lab host no longer exists). The repair itself ran on the published
template live and in the container cases on the proof page.

## 6. Other trust policies (added 16 Dec after plan round 2)

- Every repository in the template uses pacman's default trust level: the Qubes repository drop-ins carry no
  SigLevel (qubes-builder-archlinux 02f6d3b `repos/archlinux-qubes-repo-4.3-current.conf`), the builder adds
  `SigLevel = PackageRequired` for multilib (`template_archlinux/04_install_qubes.sh` line 28), and the global
  default is TrustedOnly (pacman.conf(5) 7.1.0, lines 345-362).
- pacman.conf(5) 7.1.0 line 351: TrustAll requires the key to be in the keyring but no trust level. pacman 7.1.0
  `lib/libalpm/signing.c` lines 826-861: a VALID signature of unknown validity passes when unknown trust is allowed.
  So under TrustAll a re-imported published key would be accepted. Lines 676-697 accept only GPG_ERR_NO_ERROR and
  GPG_ERR_KEY_EXPIRED as good; a revoked key's signature is expected to report a revocation error (gpgme's status for
  a revoked key, not read in gpgme's source here) and so be refused. Not tested.
- Under TrustAll the attacker doesn't need the published key: any key in the keyring passes, and for a signature
  from an unknown key pacman asks to import it from WKD or a keyserver (`signing.c` lines 942-954,
  `_alpm_key_import` lines 471-500), a question that `--noconfirm` answers with its preset, yes
  (`src/pacman/util.c` `yesno()` preset 1, `question()` lines 1736-1739). Source reading; not tested.

## Model record

| Step | Model |
|---|---|
| sources, container run, this fact sheet, decision | Claude Opus 5.5 (this session, PI_MODEL=claude-opus-5-5) |
| plan review (round 2) | GPT 6.3 Astra (council round 2, --kind plan) |
| reply text | Claude Fable 5.1 via prose_writer.py (reply-demi/writer-MODEL.txt) |
| reply cut round | council critic, see COUNCIL/RESUBMIT-V3-core-agent-linux-712-reply-demi/round-1 |
