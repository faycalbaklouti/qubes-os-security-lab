The AEM media's filesystem label becomes part of paths in the initramfs and in dom0, but unseal only checks that the label starts with "aem". An ext4 label may contain "/". At boot, a stick labelled `aem/../../../lib` makes seal write the freshness token to /var/lib/secret.fre and mounts the stick over /usr/lib. Installing on a stick labelled `../qubes` moves /var/lib/qubes to /var/lib/anti-evil-maid/aem. Seal also follows a symlinked `aem` on the stick and deletes and rewrites `tpms` at the target.

This is a bug rather than a security issue because AEM doesn't protect against someone changing its media. It affects media prepared elsewhere and then enrolled with anti-evil-maid-install, and media that someone has changed.

Apply the installer's existing `-s` check wherever a label becomes part of a path.

- Move the check into anti-evil-maid-lib as `validlabel()`. Drop the SC2102 suppression because CI's shellcheck 0.11.0 no longer reports it.
- Unseal, seal and the install rename now reject labels that fail `validlabel()`. Seal must check the suffix cached at boot because previously installed media boot an older initramfs whose unseal lacks this check.
- `synctpms()` now refuses to sync if `<mount>/aem` is a symlink. A symlinked `aem/tpms` needs no check: `rm -rf` removes the link itself. `mkdir` then creates a directory on the stick.

[collapsed: Testing and verification]

[collapsed: Install on a stick labelled ../qubes]

[collapsed: Boot with the stick labelled aem/../../../lib]

[collapsed: Manual seal with the stick's aem a symlink to /root/victim]

Fixes QubesOS/qubes-issues#11382

Written with AI assistance: AI models found the bug; Claude Opus 5.5 rewrote the patch and this text and ran the tests in the VM, and no step was checked by hand.
