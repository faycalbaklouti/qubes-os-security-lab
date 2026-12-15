`anti-evil-maid` checks `[[ "$LABEL" != "aem"* ]]` on the external AEM filesystem label, allowing ext4 labels with `/` (such as `aem/../../../lib`) to traverse outside the intended mount/state paths during seal and unseal.

Validate the label strictly in both seal and unseal, refuse symlinks in AEM paths, mount AEM media with `nosuid,nodev,noexec`, and fix the slot glob bug.

Tested in a Fedora 41 container with real path-resolution logic and `tpm2-tools` + `swtpm`. Not tested on a live TPM boot.

Fixes QubesOS/qubes-issues#11382

Written with AI assistance.
