BLOCKING: none

NON-BLOCKING:
- Smallest fix | Apply the existing installer label rule wherever a label enters a path, and refuse a symlinked `aem` directory before syncing. The diff does only that.
- State ownership | `sbin/anti-evil-maid-lib:88-95` owns label validation. `sbin/anti-evil-maid-install:77-78,180` checks the new and old labels. `90anti-evil-maid/anti-evil-maid-unseal:57-58` checks the device label. `sbin/anti-evil-maid-seal:42-47` checks the cached or supplied suffix independently. `synctpms()` owns the destination check at `sbin/anti-evil-maid-lib:138-141`.
- Existing helpers | Searched for `LABEL_PREFIX`, `LABEL_SUFFIX_CHARS`, `validlabel`, `SUFFIX_CACHE`, `suffixtoslotfile`, `synctpms` and symlink checks. The installer had the only suffix validator. The library already owns the prefix and sync operation. No existing test fixtures.
- Deletions | None. Removing the seal check leaves older initramfs caches unchecked. Removing the symlink check leaves the demonstrated deletion outside the media possible even with a valid label. No tests were added or changed. The supplied VM results check observable filesystem effects.
- Public behaviour | Unseal replaces the prefix-only check, install replaces the nonempty old-label check, and seal rejects invalid suffixes. Sync now fails on a symlinked parent. Valid suffixes, defaults, mount options and existing tests are unchanged.
- Verification scope | `anti-evil-maid.spec.in:70-77` does regenerate the system initramfs. Keep the distinction between that and an existing external device's own initramfs. The supplied results cover a Fedora VM with a software TPM, not a hardware TXT boot.

CHOICE: n/a

VERDICT: ship
