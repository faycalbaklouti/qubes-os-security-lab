Anyone who controls one of the template's update mirrors can get a package installed as root in a community Arch Linux template. They sign it with the pacman master secret key, which every template image built since f077e5e (January 2021) ships in /etc/pacman.d/gnupg/private-keys-v1.d, and which anyone can copy out of the public template RPM. In QubesOS/qubes-issues#11350 I showed this on the published R4.3 template on Qubes OS 4.3.2. pacman with `SigLevel = Required` installed a package signed with the copied key, and it refused one signed with an unrelated key. The package compromises the template and every qube based on it, and that includes clones and standalone qubes made from it. HTTPS to the mirror is the only protection left.

The cause is that f077e5e made chroot_setup() call setup_volatile_secret_key_dir without the chroot path. The ramfs is then mounted on the build host's key directory, not the chroot's. So pacman-key --init in the bootstrap writes the key to disk, and pacstrap copies it into the template.

With this change, arch-chroot-lite mounts the ramfs in the chroot again. Each new secret key now exists only in memory, and only for one arch-chroot-lite call. The master public keys stay in the keyring, and those are what pacman needs to verify packages. Because the key is gone after each call, each step that needs it now creates it in the same call:

- prepare-chroot-base populates the template's keyring right after pacstrap. The install script of archlinux-keyring can't sign keys there any more, so the build log now shows "There is no secret key available to sign with". Without the populate step, the image would keep the older keyring from the bootstrap tarball, and three Arch packager keys in that keyring expire on 31 Dec 2026.
- 04_install_qubes.sh creates the key in the same call that adds and locally signs the Qubes repository key.

arch-chroot-lite now also marks the bootstrap's key directory immutable. prepare-chroot-base clears that flag on exit, so the cached bootstrap can still be deleted. This brings back the December 2020 design from 3f51a9e.

This PR doesn't fix installed templates. They keep their key until they are re-keyed, which is QubesOS/qubes-core-agent-linux#712.

<details><summary><strong>Testing and verification</strong></summary>

I used builderv2 in the Qubes CI container to build this PR, stock 02f6d3b, and this PR reverted. Then I installed the stock and fixed template RPMs with qvm-template on Qubes OS 4.3.2 and booted them. In the stock template, the disk under the ramfs holds a 3787-byte secret key file. In the fixed template, that directory holds only the README and is immutable, and the ramfs is mounted over it. That stays true when the build reuses a cached bootstrap that already has the key on disk. Apart from the local master keys, the fixed image has the same 182 keys as stock, with the same trust and expiry. In the fixed template, pacman with `LocalFileSigLevel = Required` installs signed Arch and Qubes packages, and it refuses a package signed by an unknown key. I didn't test builder v1. I also didn't test mirror downloads in the booted template, because the test system gives templates no network, so I ran that part in a chroot of each image instead. All logs and scripts are at PROOF_URL.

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
