An attacker controlling an update mirror of a community Arch Linux template can get a package installed as root in the template. It then runs in every qube based on that template. The template's pacman trusts a master key whose secret part ships in the public template package. Those qubes can also read that key from the root volume. I showed this on Qubes OS 4.3.2 with the published template. Pacman installed a package from a test repository signed with that key but refused it after the patched qubes-vm-core upgrade.

Affected are templates built since qubes-builder-archlinux f077e5e (January 2021), their clones and standalone qubes. In a running template, the ramfs on `private-keys-v1.d` hides the key file on the root volume.

On upgrade, qubes-vm-core uses pacman's configured keyring (GPGDir) for each key file below the ramfs. It signs the installed keyrings' keys with another master key, then deletes the published key from that keyring and its file from the root volume. With the default GPGDir, the new master key exists only in the ramfs. Keys added by hand in a running template stay valid because their signing master key stays. If signing fails, nothing is deleted and updates keep working. One line on stderr says so, and the next upgrade tries again.

The repair misses systems where someone deleted or moved the key file below the ramfs by hand.

QubesOS/qubes-builder-archlinux#83 fixes new images. Each PR works independently.

<details><summary><strong>Testing and verification</strong></summary>

On Qubes OS 4.3.2, I tested three makepkg builds of v4.3.48 on fresh clones of the published archlinux 4.3.0-202608190001 template: control, posted (4.3.48-5) and revised (4.3.48-6). With the default GPGDir, the control kept the key file and pacman installed the test package. This revision removed the file and pacman refused the package, even after a second upgrade, after a restart and in an app qube. With GPGDir set to /var/lib/pacman-gnupg, pacman still trusted the key and installed the package on 4.3.48-5 but refused it on 4.3.48-6. After a restart, the control and revised builds both upgraded 311 packages (exit 0), excluding the X server packages held back by QubesOS/qubes-issues#11425. A key added by hand before the upgrade still verified. R4.2 had only container keyring tests (full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eb3d25de4a2bbf9364a5f02df59e39ab7e15e0d8/proofs/QubesOS__qubes-core-agent-linux__712-arch-keyring/README.md).

</details>

<details><summary>Control package 4.3.48-1, after the upgrade</summary>

```
  key files on the root volume below it: 88F86644797BFA44B3B740C4E0B2C31590A66331.key
  pacman-key --verify forged.pkg.tar.zst.sig: exit 0  (gpg: Good signature from "Pacman Keyring Master Key <pacman@localhost>" [ultimate] )
  marker file: installed from a repository signed with the published key
```

</details>

<details><summary>This commit, 4.3.48-6, during and after the upgrade</summary>

```
  | Removed pacman master key 3FF924EEA0351AFC5418560C1EFEB636D53371BA: its secret part was on the root volume.
  key files on the root volume below it: none
  pacman-key --verify forged.pkg.tar.zst.sig: exit 1  (gpg: Can't check signature: No public key ==> ERROR: The signature verification for /root/testrepo/forged.pkg.tar.zst.sig failed. )
    error: testrepo: key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" is unknown
```

</details>

<details><summary>GPGDir moved to /var/lib/pacman-gnupg, after the upgrade: 4.3.48-5 vs. 4.3.48-6</summary>

```
  4.3.48-5:
  | Removed pacman master key 3FF924EEA0351AFC5418560C1EFEB636D53371BA: its secret part was on the root volume.
  pacman's keyring: published key present, validity u; ownertrust entry: 1; master keys (pacman@localhost): 1; keys with full or ultimate validity: 83
  pacman -Sy published-key-test (repository signed with the published key, SigLevel = Required, GPGDir /var/lib/pacman-gnupg): exit 0
    installing published-key-test...
  4.3.48-6:
  | Removed pacman master key 3FF924EEA0351AFC5418560C1EFEB636D53371BA: its secret part was on the root volume.
  pacman's keyring: published key absent; ownertrust entry: 0; master keys (pacman@localhost): 1; keys with full or ultimate validity: 83
  pacman -Sy published-key-test (repository signed with the published key, SigLevel = Required, GPGDir /var/lib/pacman-gnupg): exit 1
    error: testrepo: key "3FF924EEA0351AFC5418560C1EFEB636D53371BA" is unknown
```

</details>

Related to QubesOS/qubes-issues#11350

Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand (models: code by Claude Fable 5.2 and Claude Opus 5.5; text by Claude Opus 5.5; review by Claude Fable 5.2, Claude Opus 5.5, GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon).
