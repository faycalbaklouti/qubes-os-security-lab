An attacker controlling a community Arch Linux template's update mirror can have a package installed as root in the template. They sign it with the pacman master secret key. Every image built since f077e5e (January 2021) ships it in /etc/pacman.d/gnupg/private-keys-v1.d. Anyone can copy it from the public template RPM. On the published R4.3 template on Qubes OS 4.3.2, pacman with `SigLevel = Required` installed a package signed with the copied key and refused one signed with an unrelated key (QubesOS/qubes-issues#11350). The package compromises the template and every qube based on it. Clones and standalone qubes made from such a template carry the same key. HTTPS to the mirror is the only protection left.

Since f077e5e, chroot_setup() calls setup_volatile_secret_key_dir without the chroot path. This mounts the ramfs on the build host's key directory instead of the chroot's. pacman-key writes the bootstrap key to disk, and pacstrap copies it into the template.

arch-chroot-lite mounts the ramfs in the chroot again. Each new secret key exists only in memory for one call. The master public keys remain in the keyring for package verification. Each step that needs a secret key now creates it in the same call:

- prepare-chroot-base populates the template's keyring right after pacstrap. The archlinux-keyring install script can no longer sign keys there, so the build now logs "There is no secret key available to sign with". Otherwise the image would keep the bootstrap tarball's older keyring, where three Arch packager keys expire on 31 Dec 2026.
- 04_install_qubes.sh creates the key in the same call that adds and locally signs the Qubes repository key.

arch-chroot-lite marks the bootstrap's key directory immutable. prepare-chroot-base clears the flag on exit to allow deletion of the cached bootstrap. This restores the December 2020 design (3f51a9e).

Installed templates keep their key until they are re-keyed. QubesOS/qubes-core-agent-linux#712 does that on upgrade.

[collapsed: Testing and verification]

[collapsed: Decisive lines]

Related to QubesOS/qubes-issues#11350

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the builds and the boot tests, with nothing checked by hand.
