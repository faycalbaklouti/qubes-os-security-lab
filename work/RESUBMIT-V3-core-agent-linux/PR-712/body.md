An attacker controlling an update mirror of a community Arch Linux template can get a package installed as root in the template. It then runs in every qube based on that template. The template's pacman trusts a master key whose secret part ships in the public template package. Those qubes can also read that key from the root volume. I showed this on Qubes OS 4.3.2 with the published template. Pacman installed a package from a test repository signed with that key but refused it after the patched qubes-vm-core upgrade.

Affected are templates built since qubes-builder-archlinux f077e5e (January 2021), their clones and standalone qubes. In a running template, the ramfs on `private-keys-v1.d` hides the key file on the root volume.

On upgrade, for each key file below the ramfs, qubes-vm-core signs the installed keyrings' keys with a master key held only in the ramfs. It then deletes the published key from the keyring and its file from the root volume. Keys added by hand in a running template stay valid because their signing master key stays. If signing fails, nothing is deleted and updates keep working. One line on stderr says so, and the next upgrade tries again.

The repair misses systems with only the key file deleted by hand or a custom GPGDir.

QubesOS/qubes-builder-archlinux#83 fixes new images. Each PR works independently.

<details><summary><strong>Testing and verification</strong></summary>

I tested makepkg builds of v4.3.48 with and without this commit on Qubes OS 4.3.2, each run on a fresh clone of the published archlinux 4.3.0-202608190001 template. With the control build, the key file stayed on the root volume and pacman installed the test package. With this commit, the key file was gone and pacman refused the package, even after a second upgrade, after a restart and in an app qube. On the repaired template, `pacman -Syu` upgraded 308 packages (exit 0), and a key added by hand before the upgrade still verified. R4.2 had only container keyring tests (full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a3e2a986031826bc0e40f162281a3b30f06cbbe/proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/README.md).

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

Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.
