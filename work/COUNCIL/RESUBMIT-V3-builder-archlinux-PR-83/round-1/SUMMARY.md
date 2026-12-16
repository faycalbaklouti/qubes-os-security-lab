# Council RESUBMIT-V3-builder-archlinux-PR-83, round 1 (prose, QubesOS/qubes-builder-archlinux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 17 cuts applied, 0 not found | - | - | 53 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 42 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-builder-archlinux-PR-83/round-1/cut-body.md` (17 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An attacker who controls one of the template's update mirrors can get a package installed as root in a community Arch Linux template." WITH "An attacker controlling a community Arch Linux template's update mirror can have a package installed as root in the template."
- REPLACE "They sign it with the pacman master secret key, which every template image built since f077e5e (January 2021) ships in /etc/pacman.d/gnupg/private-keys-v1.d, and which anyone can copy out of the public template RPM." WITH "They sign it with the pacman master secret key. Every image built since f077e5e (January 2021) ships it in /etc/pacman.d/gnupg/private-keys-v1.d. Anyone can copy it from the public template RPM."
- REPLACE "In QubesOS/qubes-issues#11350 I showed this on the published R4.3 template on Qubes OS 4.3.2. pacman with `SigLevel = Required` installed a package signed with the copied key, and it refused one signed with an unrelated key." WITH "On the published R4.3 template on Qubes OS 4.3.2, pacman with `SigLevel = Required` installed a package signed with the copied key and refused one signed with an unrelated key (QubesOS/qubes-issues#11350)."
- REPLACE "The cause is that f077e5e made chroot_setup() call setup_volatile_secret_key_dir without the chroot path." WITH "Since f077e5e, chroot_setup() calls setup_volatile_secret_key_dir without the chroot path."
- REPLACE "The ramfs is then mounted on the key directory of the build host instead of the one in the chroot." WITH "This mounts the ramfs on the build host's key directory instead of the chroot's."
- REPLACE "So pacman-key writes the key it creates in the bootstrap to disk, and pacstrap copies it into the template." WITH "pacman-key writes the bootstrap key to disk, and pacstrap copies it into the template."
- REPLACE "With this change, arch-chroot-lite mounts the ramfs in the chroot again. Each new secret key now exists only in memory, and only for one arch-chroot-lite call." WITH "arch-chroot-lite mounts the ramfs in the chroot again. Each new secret key exists only in memory for one call."
- REPLACE "The master public keys stay in the keyring, and those are what pacman needs to verify packages." WITH "The master public keys remain in the keyring for package verification."
- REPLACE "Because the key is gone after each call, each step that needs it now creates it in the same call:" WITH "Each step that needs a secret key now creates it in the same call:"
- REPLACE "The install script of archlinux-keyring can't sign keys there any more, so the build log now shows" WITH "The archlinux-keyring install script can no longer sign keys there, so the build now logs"
- REPLACE "Without the populate step, the image would keep the older keyring from the bootstrap tarball, and three Arch packager keys in that keyring expire on 31 Dec 2026." WITH "Otherwise the image would keep the bootstrap tarball's older keyring, where three Arch packager keys expire on 31 Dec 2026."
- REPLACE "arch-chroot-lite now also marks the bootstrap's key directory immutable. prepare-chroot-base clears that flag on exit, so the cached bootstrap can still be deleted." WITH "arch-chroot-lite marks the bootstrap's key directory immutable. prepare-chroot-base clears the flag on exit to allow deletion of the cached bootstrap."
- REPLACE "This brings back the December 2020 design from 3f51a9e." WITH "This restores the December 2020 design (3f51a9e)."
- REPLACE "I used builderv2 in the Qubes CI container to build this PR, stock 02f6d3b, and this PR reverted." WITH "I built this PR, stock 02f6d3b and the reverted PR with builderv2 in the Qubes CI container."
- REPLACE "In the fixed template, that directory holds only the README and is immutable, and the ramfs is mounted over it." WITH "In the fixed template, the immutable directory beneath the ramfs holds only the README."
- REPLACE "That stays true when the build reuses a cached bootstrap that already has the key on disk." WITH "This also holds with a cached bootstrap containing the key on disk."
- REPLACE "I didn't test builder v1. I also didn't test mirror downloads in the booted template, because the test system gives templates no network, so I ran that part in a chroot of each image instead." WITH "I didn't test builder v1. The booted templates had no network, so I tested mirror downloads only in a chroot of each image."

### Reader

1. The community Arch Linux template ships a private signing key that pacman trusts. This PR fixes the build so future images contain only the public keys. A separate PR replaces the exposed key on existing installations.

2. Anyone who controls an affected template's update mirror can get a malicious package installed as root despite mandatory signature checks. This affects community Arch Linux templates built since January 2021, their dependent qubes, clones and standalone qubes.

3. It mounts the temporary key directory inside the chroot again. Build steps that need a private key create and use it within a single chroot call. The build also refreshes the Arch keyring after pacstrap and clears the immutable flag so the cached bootstrap can be deleted.

4. The private keys disappear when each chroot call ends, while the public keys remain available for package verification. Refreshing the keyring explicitly avoids shipping an older set of packager keys because the installation script can no longer sign them itself.

5. I'd check that fresh and cached builds both produce images without private keys, that legitimate Arch and Qubes updates still work, and that the signing warning is harmless. I'd also check whether the companion PR covers existing clones and standalone qubes.

6. I would have skimmed these sentences:

   > Every image built since f077e5e (January 2021) ships it in /etc/pacman.d/gnupg/private-keys-v1.d.

   > On the published R4.3 template on Qubes OS 4.3.2, pacman with `SigLevel = Required` installed a package signed with the copied key and refused one signed with an unrelated key (QubesOS/qubes-issues#11350).

   > This restores the December 2020 design (3f51a9e).

7. Yes. The build now emits a signing error by design. I'd want to see evidence that the resulting template still accepts legitimate updates and rejects packages signed with the exposed key.
