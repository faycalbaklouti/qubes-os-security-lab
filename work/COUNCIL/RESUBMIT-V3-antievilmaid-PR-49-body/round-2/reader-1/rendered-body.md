The initramfs and dom0 use the AEM filesystem label in paths, but unseal only checks that the label starts with "aem". An ext4 label may contain "/". At boot, a stick labelled `aem/../../../lib` makes seal write the freshness token to /var/lib/secret.fre. Seal then mounts the stick over /usr/lib. Installing on a stick labelled `../qubes` moves /var/lib/qubes to /var/lib/anti-evil-maid/aem. Seal also follows a symlinked `aem` on the stick and deletes and rewrites `tpms` at the target.

This is a bug rather than a security issue because AEM doesn't protect against someone changing its media. It affects media prepared elsewhere and then enrolled with anti-evil-maid-install, and modified media.

Reuse the installer's `-s` check wherever labels enter paths.

- Move the check into anti-evil-maid-lib as `validlabel()`. Drop the SC2102 suppression because CI's shellcheck 0.11.0 no longer reports it.
- Unseal, seal and the install rename now reject labels that fail `validlabel()`. Seal must check the cached suffix because older installations boot an initramfs that skips this check during unseal.
- `synctpms()` now refuses to sync if `<mount>/aem` is a symlink. A symlinked `aem/tpms` needs no check. `rm -rf` removes the link and `mkdir` creates a directory on the stick.

[collapsed: Testing and verification]

[collapsed: Install on a stick labelled ../qubes]

[collapsed: Boot with the stick labelled aem/../../../lib]

[collapsed: Manual seal with the stick's aem a symlink to /root/victim]

Fixes QubesOS/qubes-issues#11382

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests in the VM, with no step checked by hand.
