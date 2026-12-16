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
