# Facts for the body of QubesOS/qubes-core-agent-linux#712 (revision, 16 Dec 2026)

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux) from the final diff (commit `b073a3fa`, tree `a65edfa3`), the
proof page and its logs; based on the fact sheet of lane w2b (15 Dec), checked against the same tree. Places: V visible,
T the bold "Testing and verification" fold, F a plain trace fold, X drop. PROOF_URL is the proof page once published
(`proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/README.md` in the tracker).

Title: `archlinux: stop trusting the published pacman master key [sec:high]` (the commit subject plus the tag; the PR's
current title, "archlinux: remediate leaked pacman master key on upgrade", describes the old four-file version).

## Security grounds (V, first lines)

- Attacker: whoever controls one of the template's update mirrors. Also a qube based on the template, which can read the
  secret key from the root volume.
- Effect and boundary: pacman in the template accepts packages signed with a master key whose secret part ships in the
  public template package, so the attacker's package is installed as root in the template and runs in every qube based on
  it.
- Precondition: a community Arch Linux template built since qubes-builder-archlinux f077e5e (January 2021), its clones and
  standalone qubes. Community templates are opt-in.
- Shown: on Qubes OS 4.3.2 with the published template archlinux 4.3.0-202608190001, pacman installed a package from a test
  repository signed with the key taken from the template package; after upgrading qubes-vm-core with this change it
  refused it ("key ... is unknown"), also after a second upgrade, a restart and in an app qube.

## What the change does and why (V)

- Cause: the key file sits on the root volume below the ramfs that is mounted on `private-keys-v1.d`. A running template
  hides it; a bind mount shows it.
- The change, in the upgrade scriptlet of qubes-vm-core (`post_upgrade()`): for each key file found below the ramfs, sign
  the keys of the installed keyrings with a master key that exists only in the ramfs, then delete the published key from
  the keyring and its file from the root volume.
- If signing fails, nothing is deleted, updates keep working, one line on stderr says so, and the next upgrade tries again.
- Keys added by hand in a running template stay valid, because their signatures come from a master key the repair doesn't
  delete.
- Why here (only if a maintainer asks): qubes-vm-core owns the ramfs line meant to keep the key off the disk, and this
  scriptlet already makes such one-time repairs inline. The ramfs test and the two `pacman-key` calls are those of
  `populate_keyring()` in qubes-meta-packages.
- Limit (one sentence): a system where only the key file was deleted by hand is not detected, and a custom GPGDir is not
  handled.
- New images are fixed in the builder by QubesOS/qubes-builder-archlinux#83 (ours, open); each PR works on its own.
- Last line before the disclosure: `Related to QubesOS/qubes-issues#11350` (the issue also needs the builder change).

## Testing and verification (T, three to five sentences)

- Where: Qubes OS 4.3.2 with the published template archlinux 4.3.0-202608190001; each run on a fresh clone. Arch packages
  built with makepkg from v4.3.48 (control, pkgrel 1) and from v4.3.48 plus this commit (pkgrel 5); `PKGBUILD.install` is
  identical on v4.3.48 and main, and the installed scriptlet's sha256 matches the commit's file.
- Before and after: with the control package the key file stays on the root volume and the test package from the
  repository signed with the published key installs; with this commit the key file is gone and the package is refused,
  after a second upgrade, a restart and in an app qube too; the control on another fresh clone behaved as before.
- Normal use: a full `pacman -Syu` of the repaired template upgraded 308 packages and installed 30, exit status 0, every
  package verified by the repaired keyring; a key added by hand before the upgrade still verifies; one transaction that
  also upgrades archlinux-keyring works; a normal user can run `pacman-key -l` right after the upgrade.
- Container cases on the R4.3 and R4.2 keyrings cover a build chroot without the ramfs, a second run, a failing
  `--populate` (nothing deleted, updates keep working) and keys added in an earlier boot. No R4.2 template ran live.
- Proof page: PROOF_URL

## Decisive lines (F, two short folds; verbatim from `logs/live/arm-control.log` and `logs/live/arm-patched.log`)

Control package 4.3.48-1, after the upgrade:
```
  key files on the root volume below it: 88F86644797BFA44B3B740C4E0B2C31590A66331.key
  pacman-key --verify forged.pkg.tar.zst.sig: exit 0  (gpg: Good signature from "Pacman Keyring Master Key <pacman@localhost>" [ultimate] )
  marker file: installed from a repository signed with the published key
```

This commit, 4.3.48-5, the upgrade and after it:
```
  | Removed pacman master key 3FF924EEA0351AFC5418560C1EFEB636D53371BA: its secret part was on the root volume.
  key files on the root volume below it: none
  pacman-key --verify forged.pkg.tar.zst.sig: exit 1  (gpg: Can't check signature: No public key ==> ERROR: The signature verification for /root/testrepo/forged.pkg.tar.zst.sig failed. )
    error: testrepo: key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" is unknown
```

## Drop (X)

The 719-line program, ALPM hook, `mode=000`, fingerprints and rollback of the old version (all gone); lab qube names and
the test host; KSM state (the proof page states it; no result depends on timing or memory); the review rounds; earlier tries.

## Model record (for the proof page and the disclosure; added by the lane, not by the writer)

| Step | Model | Source |
|---|---|---|
| finding | not recorded | RESUBMIT-ATTRIB/attribution.json |
| first patch (replaced) | Gemini 4 Neon | attribution.json |
| this patch | Claude Fable 5.2 (ca6cb7d9: design, block, comments); Claude Opus 5.5 (rounds 3-4 and the 16 Dec message change) | w2b DECISION.md; this lane |
| container cases, builds, live arms | Claude Fable 5.2 (until 14 Dec 22:05 UTC), Claude Opus 5.5 | w2b queue item |
| review | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 (RCALW2B-712 rounds 1-6); GPT 6.3 Astra (RV3CAL-712 round 1, final tree) | council records |
| text | Claude Opus 5.5 (prose_writer), cut round by the council's critic | RV3CAL-712-PROSE |
