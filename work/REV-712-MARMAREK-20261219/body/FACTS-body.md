# Facts for the changed parts of the PR description of QubesOS/qubes-core-agent-linux#712

The PR is open and a maintainer has read its description. Only the parts that the revised commit changes are rewritten; every
other sentence stays word for word. The full current description is at the end of this file.

## What changed in the code (the revised commit)

The maintainer (marmarek) asked on the `pacman-key --gpgdir "$gnupg"` line: "Why `--gpgdir`? The intention is to adjust keyring
that pacman will use, regardless of its location, no?" The revision drops `--gpgdir`, so `pacman-key` signs and deletes in the
keyring that pacman.conf names (GPGDir, default /etc/pacman.d/gnupg). The fingerprint of the key file is now looked up in that
keyring too. The ramfs test and the bind mount that shows the key file stay on /etc/pacman.d/gnupg, where this package's fstab
line mounts the ramfs. With the default GPGDir, the new master key exists only in the ramfs. If GPGDir points to a directory
without a ramfs, pacman-key creates the new master key on disk there, as it does for any key the user makes in that layout.

## Piece 1: the third paragraph

Current text:
> On upgrade, for each key file below the ramfs, qubes-vm-core signs the installed keyrings' keys with a master key held only in
> the ramfs. It then deletes the published key from the keyring and its file from the root volume. Keys added by hand in a running
> template stay valid because their signing master key stays. If signing fails, nothing is deleted and updates keep working. One
> line on stderr says so, and the next upgrade tries again.

What has to change: the first two sentences. The keyring is now the one pacman uses, wherever GPGDir points, and the new master
key is held only in the ramfs with the default GPGDir. The last three sentences stay as they are.

## Piece 2: the limitation sentence

Current text:
> The repair misses systems with only the key file deleted by hand or a custom GPGDir.

What has to change: a moved GPGDir is now handled. The repair still finds the published key only by its file below the ramfs, so it
misses systems where that file was deleted or moved by hand (for example the whole keyring directory moved with `mv`).

## Piece 3: the body of the bold "Testing and verification" fold (three to five plain sentences, ends with the proof link)

- Where: Qubes OS 4.3.2 on bare metal. Each run used a fresh clone of the published archlinux 4.3.0-202608190001 template.
- Packages: makepkg builds of v4.3.48 without the commit (4.3.48-1), with the posted version (4.3.48-5) and with this revision
  (4.3.48-6). The scriptlet of 4.3.48-6 is byte-identical to this commit's archlinux/PKGBUILD.install, which is the same file on
  v4.3.48 and on main.
- Default GPGDir: without the commit, the key file stayed and pacman installed the test package signed with the published key.
  With this revision, the key file was gone and pacman refused the package, also after a second upgrade, after a restart and in an
  app qube. A key added by hand before the upgrade still verified.
- GPGDir moved (the keyring copied to /var/lib/pacman-gnupg and GPGDir set in pacman.conf): the posted version 4.3.48-5 removed the
  key from /etc/pacman.d/gnupg, but pacman's keyring still trusted it and the test package installed. With this revision pacman
  refused it. The same held with only the keyring files moved.
- Normal use: after a restart, the upgrade of all packages except the three X server packages that QubesOS/qubes-issues#11425 holds
  back upgraded 311 packages and installed 30 (exit 0), and `pacman -S` installed an Arch and a Qubes package. Results were the
  same with and without the commit. The host's qubes have no network, so pacman read a copy of that day's Arch and Qubes
  repositories.
- Not tested live: an R4.2 template (container keyring tests only, as before).
- Proof link: PROOF_URL (write it as "full logs: PROOF_URL" at the end of the fold, as the current text does).

## The current description, as posted

An attacker controlling an update mirror of a community Arch Linux template can get a package installed as root in the template. It then runs in every qube based on that template. The template's pacman trusts a master key whose secret part ships in the public template package. Those qubes can also read that key from the root volume. I showed this on Qubes OS 4.3.2 with the published template. Pacman installed a package from a test repository signed with that key but refused it after the patched qubes-vm-core upgrade.

Affected are templates built since qubes-builder-archlinux f077e5e (January 2021), their clones and standalone qubes. In a running template, the ramfs on `private-keys-v1.d` hides the key file on the root volume.

On upgrade, for each key file below the ramfs, qubes-vm-core signs the installed keyrings' keys with a master key held only in the ramfs. It then deletes the published key from the keyring and its file from the root volume. Keys added by hand in a running template stay valid because their signing master key stays. If signing fails, nothing is deleted and updates keep working. One line on stderr says so, and the next upgrade tries again.

The repair misses systems with only the key file deleted by hand or a custom GPGDir.

QubesOS/qubes-builder-archlinux#83 fixes new images. Each PR works independently.

<details><summary><strong>Testing and verification</strong></summary>

I tested makepkg builds of v4.3.48 with and without this commit on Qubes OS 4.3.2, each run on a fresh clone of the published archlinux 4.3.0-202608190001 template. With the control build, the key file stayed on the root volume and pacman installed the test package. With this commit, the key file was gone and pacman refused the package, even after a second upgrade, after a restart and in an app qube. On the repaired template, `pacman -Syu` upgraded 308 packages (exit 0), and a key added by hand before the upgrade still verified. R4.2 had only container keyring tests (full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a3e2a986031826bc0e40f162281a3b30f06cbbe/proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/README.md).

</details>

(trace folds and trailer lines follow; they are not part of this task)
