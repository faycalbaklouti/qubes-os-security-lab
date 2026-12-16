An attacker controlling an update mirror of a community Arch Linux template can get a package installed as root in the template. It then runs in every qube based on that template. The template's pacman trusts a master key whose secret part ships in the public template package. A qube based on the template can also read that key from the root volume.  Pacman installed a package from a test repository signed with that key but refused the same package after the patched qubes-vm-core upgrade.

Affected are templates built since qubes-builder-archlinux f077e5e (January 2021), their clones and standalone qubes. In a running template, the ramfs on `private-keys-v1.d` hides the key file on the root volume. A bind mount reveals it.

On upgrade, for each key file below the ramfs, qubes-vm-core signs the installed keyrings' keys with a master key held only in the ramfs. It then deletes the published key from the keyring and its file from the root volume. Keys added by hand in a running template stay valid because the repair keeps their signing master key. If signing fails, nothing is deleted and updates keep working. One line on stderr says so, and the next upgrade tries again.

The repair misses systems where only the key file was deleted by hand and doesn't handle a custom GPGDir.

QubesOS/qubes-builder-archlinux#83 fixes new images. Each PR works independently.

[collapsed: Testing and verification]

[collapsed: Control package 4.3.48-1, after the upgrade]

[collapsed: This commit, 4.3.48-5, during and after the upgrade]

Related to QubesOS/qubes-issues#11350

Written with AI assistance: AI models found the bug, wrote the patch and this description and ran the tests on Qubes OS 4.3.2, and no step was done by hand.
