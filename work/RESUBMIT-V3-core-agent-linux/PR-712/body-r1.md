An attacker who controls one of a template's update mirrors can get a package installed as root in a community Arch Linux template, and from there it runs in every qube based on that template. This works because pacman in the template trusts a master key whose secret part ships in the public template package. A qube based on the template can also read that key from the root volume. I showed this on Qubes OS 4.3.2 with the published template archlinux 4.3.0-202608190001. There, pacman installed a package from a test repository signed with the key taken from the template package. After upgrading qubes-vm-core with this change, pacman refused it.

Affected are templates built since qubes-builder-archlinux f077e5e (January 2021), their clones and standalone qubes. The key file sits on the root volume, below the ramfs that is mounted on `private-keys-v1.d`. A running template hides it, but a bind mount shows it.

The change applies when qubes-vm-core is upgraded. For each key file found below the ramfs, it signs the keys of the installed keyrings with a master key that exists only in the ramfs. It then deletes the published key from the keyring and deletes its file from the root volume. Keys added by hand in a running template stay valid, because their signatures come from a master key the repair doesn't delete. If signing fails, nothing is deleted and updates keep working. One line on stderr says so, and the next upgrade tries again.

The change does not cover two cases. It doesn't detect a system where someone deleted only the key file by hand, and it doesn't handle a custom GPGDir.

QubesOS/qubes-builder-archlinux#83 fixes new images in the builder. Each PR works on its own.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes OS 4.3.2 with the published template archlinux 4.3.0-202608190001, using a fresh clone for each run. The packages were built with makepkg from v4.3.48 and from v4.3.48 plus this commit, and `PKGBUILD.install` is the same on v4.3.48 as on main. With the v4.3.48 package, the key file stayed on the root volume and the package signed with the published key installed. With this commit, the key file was gone and pacman refused the package, also after a second upgrade, after a restart and in an app qube. Afterwards, a full `pacman -Syu` of the repaired template upgraded 308 packages with exit status 0, and a key added by hand before the upgrade still verified. Container tests on the R4.3 and R4.2 keyrings cover a build chroot without the ramfs and a failing `--populate`, but no R4.2 template ran live. Full logs are on the proof page: PROOF_URL

</details>

<details><summary>Control package 4.3.48-1, after the upgrade</summary>

```
  key files on the root volume below it: 88F86644797BFA44B3B740C4E0B2C31590A66331.key
  pacman-key --verify forged.pkg.tar.zst.sig: exit 0  (gpg: Good signature from "Pacman Keyring Master Key <pacman@localhost>" [ultimate] )
  marker file: installed from a repository signed with the published key
```

</details>

<details><summary>This commit, 4.3.48-5, during and after the upgrade</summary>

```
  | Removed pacman master key 3FF924EEA0351AFC5418560C1EFEB636D53371BA: its secret part was on the root volume.
  key files on the root volume below it: none
  pacman-key --verify forged.pkg.tar.zst.sig: exit 1  (gpg: Can't check signature: No public key ==> ERROR: The signature verification for /root/testrepo/forged.pkg.tar.zst.sig failed. )
    error: testrepo: key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" is unknown
```

</details>

Related to QubesOS/qubes-issues#11350

Written with AI assistance: AI models found the bug, wrote the patch and this description, and ran the tests on Qubes OS 4.3.2, with no step done by hand (the proof page names the model for each step).
