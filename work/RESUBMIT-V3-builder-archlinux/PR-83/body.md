An attacker controlling a community Arch Linux template's update mirror can have a package installed as root in the template. They sign it with the pacman master secret key. Every image built since f077e5e (January 2021) ships it in /etc/pacman.d/gnupg/private-keys-v1.d. Anyone can copy it from the public template RPM. On the published R4.3 template on Qubes OS 4.3.2, pacman with `SigLevel = Required` installed a package signed with the copied key and refused one signed with an unrelated key (shown in QubesOS/qubes-issues#11350). The package compromises the template and every qube based on it. Clones and standalone qubes made from such a template carry the same key. HTTPS to the mirror is the only protection left.

Since f077e5e, chroot_setup() calls setup_volatile_secret_key_dir without the chroot path. This mounts the ramfs on the build host's key directory instead of the chroot's. pacman-key writes the bootstrap key to disk, and pacstrap copies it into the template.

arch-chroot-lite mounts the ramfs in the chroot again. Each new secret key exists only in memory for one call. The master public keys remain in the keyring for package verification. Each step that needs a secret key now creates it in the same call:

- prepare-chroot-base populates the template's keyring right after pacstrap. The archlinux-keyring install script can no longer sign keys there, so the build now logs "There is no secret key available to sign with". Otherwise the image would keep the bootstrap tarball's older keyring, where three Arch packager keys expire on 31 Dec 2026.
- 04_install_qubes.sh creates the key in the same call that adds and locally signs the Qubes repository key.

arch-chroot-lite marks the bootstrap's key directory immutable. prepare-chroot-base clears the flag on exit to allow deletion of the cached bootstrap. This restores the December 2020 design (3f51a9e).

Installed templates keep their key until they are re-keyed. QubesOS/qubes-core-agent-linux#712 does that on upgrade.

<details><summary><strong>Testing and verification</strong></summary>

I built this PR, stock 02f6d3b and the reverted PR with builderv2 in the Qubes CI container. Then I installed the stock and fixed template RPMs with qvm-template on Qubes OS 4.3.2 and booted them. In the stock template, the disk under the ramfs holds a 3787-byte secret key file. In the fixed template, the immutable directory beneath the ramfs holds only the README. This also holds with a cached bootstrap containing the key on disk. Apart from the local master keys, the fixed image has the same 182 keys as stock, with the same trust and expiry. In the fixed template, pacman with `LocalFileSigLevel = Required` installs signed Arch and Qubes packages, and it refuses a package signed by an unknown key. I didn't test builder v1. The booted templates had no network, so I tested mirror downloads only in a chroot of each image. All logs and scripts are at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b9f728255137810ddc244d1de4b39f5a2d9d6c43/proofs/QubesOS__qubes-builder-archlinux__83/README.md.

</details>

<details><summary>Decisive lines</summary>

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

</details>

Related to QubesOS/qubes-issues#11350

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and the boot tests, with nothing checked by hand.
