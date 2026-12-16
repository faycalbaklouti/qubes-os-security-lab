# FACTS: QubesOS/qubes-builder-archlinux#83 (revised)

Title (new, the commit subject plus the unchanged tag): arch-chroot-lite: keep the pacman secret key out of the image [sec:high]
Repository: QubesOS/qubes-builder-archlinux, base main 02f6d3b. One commit, 3 files, +16/-3 (commit dcc84e55, tree bccb8e26). Before this revision: one commit, 5 files, +89/-6.

## Security grounds (they come first in the text)

- Attacker and what they control: anyone who controls one of the template's update mirrors. A mirror serves package files and databases but can't produce Arch or Qubes signatures.
- What they can do across the boundary: sign a package with the pacman master secret key, which anyone can copy out of the public template RPM. pacman in the template trusts that key, so it installs the package as root in the template, and that compromises the template and every qube based on it. The project's own comment in arch-chroot-lite says of this directory: "Anyone with access to the files in it can compromise the built TemplateVM and all VMs based on it."
- Precondition: a community Arch Linux template built since f077e5e (January 2021), or a clone or standalone qube made from one. HTTPS to the mirror is then the only protection left.
- What was shown (QubesOS/qubes-issues#11350, 12 Dec): in the published R4.3 template installed on Qubes OS 4.3.2, pacman installed a package from a test repository with `SigLevel = Required` that was signed with the key copied out of the public RPM, and refused one signed with an unrelated key.
- Support status: community templates are not covered by security support (marmarek on #11350), so there is no QSB. Maintainers labelled #11350 `security` and `P: major`.

## What goes wrong, for whom, when

- Every template image built since f077e5e ships the pacman master secret key on its root volume, in /etc/pacman.d/gnupg/private-keys-v1.d. All installations of the same build share that key.
- Installed templates keep their key until they are re-keyed. That is QubesOS/qubes-core-agent-linux#712, not this PR.

## Cause

- f077e5e ("extract creating volatile private-keys-v1.d to a function", labelled "No functional change") made chroot_setup() call setup_volatile_secret_key_dir without the chroot path. The function then mounts the ramfs on the build host's /etc/pacman.d/gnupg/private-keys-v1.d instead of the chroot's.
- So pacman-key --init in the bootstrap writes the master key to the bootstrap's disk, and pacstrap copies the bootstrap's keyring, key included, into the template. In the stock build of 16 Dec, the secret key in the image has the same fingerprint as the bootstrap's key.

## What the change does (behaviour)

- arch-chroot-lite mounts the ramfs in the chroot again, so each new secret key exists only in memory and only during one arch-chroot-lite call. The master public keys stay in the keyring, which is what pacman needs to verify packages.
- Each step that needs the key now creates it in the same call, the way prepare-chroot-base already does for the bootstrap:
  - prepare-chroot-base populates the template's keyring right after pacstrap, because the install script of archlinux-keyring can no longer sign keys there ("There is no secret key available to sign with"). Without this step the image would keep the older keyring of the bootstrap tarball. In the 16 Dec build, three Arch packager keys in such an image expire on 31 Dec 2026; in the stock image they are extended to 2027 and 2028.
  - 04_install_qubes.sh creates the key in the same call that adds and locally signs the Qubes repository key.
- arch-chroot-lite now marks the bootstrap's key directory immutable, so prepare-chroot-base clears that flag on exit. Otherwise the cached bootstrap can't be deleted.

## Why this design (only if a maintainer would ask)

- It brings back the December 2020 design (3f51a9e: a ramfs plus an immutable directory that holds the README) rather than adding checks after the fact.

## Verification (for the bold testing fold)

- Where: I built this PR with `./qb -t <name> template prep build` (builderv2 12fc331, community config with use-qubes-repo 4.3 testing) in the Qubes CI container on 16 Dec 2026. I also built stock 02f6d3b and this PR reverted with the same builderv2 template make targets. I installed the stock and fixed template RPMs with qvm-template on a Qubes OS 4.3.2 test system and booted them.
- Before and after: in the booted stock template, the disk beneath the ramfs holds one 3787-byte secret key file in private-keys-v1.d. The reverted build has one as well. In the booted fixed template that directory holds only the README, is immutable, and the ramfs is mounted over it.
- Normal use: apart from the local master keys, the fixed image holds the same 182 keys as stock, with the same validity, expiry, owner trust and disabled flags. It fully trusts all 5 Arch master keys and the Qubes 4.3 repository key. In the booted fixed template, pacman with `LocalFileSigLevel = Required` installs a signed Arch package (`tree`), reinstalls a signed Qubes package (`qubes-vm-passwordless-root`), and refuses a package signed by an unknown key.
- Also checked: a fixed build on a cache that already holds a stock-populated bootstrap (key on disk) still ships no key.
- Observed differences that don't matter for trust: the fixed image has 3 local master public keys (no secret parts) and their revocation certificates, against 1 in stock. During pacstrap the build log now shows "There is no secret key available to sign with" from archlinux-keyring's install script, and the populate step right after it does that work.
- Not tested: the legacy builder v1 (no longer supported); its package-build chroot sets SKIP_VOLATILE_SECRET_KEY_DIR=true and is unchanged. Also not tested: downloads from the mirrors inside the booted template, because the test system has no network for templates. That part ran in a chroot of each built image instead.
- Proof page with all logs, scripts and commands: PROOF_URL

## Decisive lines (for the plain trace fold)

```text
# stock 02f6d3b, booted; disk beneath the ramfs
on-disk secret key file count: 1
  3787 /mnt/r/etc/pacman.d/gnupg/private-keys-v1.d/8CB79A91ED6744F0B92DA0D027679D196B5CC24A.key
# this PR (dcc84e55), booted
on-disk private-keys-v1.d: mode=700 ----i---------e-------
on-disk secret key file count: 0
mount: ramfs rw,nosuid,nodev,noexec,relatime,mode=600
rc pacman -U tree-2.3.2-1-x86_64.pkg.tar.zst with LocalFileSigLevel=Required: 0
rc pacman -U qubes-vm-passwordless-root-4.3.48-1-x86_64.pkg.tar.zst with LocalFileSigLevel=Required: 0
rc pacman -U zz-untrusted-tree-2.3.2-1-x86_64.pkg.tar.zst with LocalFileSigLevel=Required: 1
```

## References

- Related to QubesOS/qubes-issues#11350
- Existing installations: QubesOS/qubes-core-agent-linux#712
- Cause: f077e5e
