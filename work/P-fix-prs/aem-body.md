The AEM scripts only check that the AEM device label starts with `aem`. ext4 labels can contain `/`, so a label like `aem/../../../lib` makes seal and unseal use paths outside the AEM directories. `anti-evil-maid-install` also renames `$AEM_DIR/$OLD_LABEL` using the device's old label unchecked, so enrolling a stick labelled `../qubes` moves `/var/lib/qubes` to `/var/lib/anti-evil-maid/aem`.

This checks the label against the characters the installer allows in seal, unseal and install, refuses symlinks on the AEM device, mounts it `nosuid,nodev,noexec`, installs `find` into the initramfs for the symlink check, and fixes the quoted slot glob in `assignslottosuffix` that gave every new AEM device slot 0.

Tested in Fedora containers: seal and unseal label handling with real ext4 labels and `tpm2-tools` + `swtpm`, and the install rename using the script's own lines against a fake root. The CI `shellcheck` commands pass. Not tested on a live TPM boot.

Fixes QubesOS/qubes-issues#11382

Written with AI assistance.
