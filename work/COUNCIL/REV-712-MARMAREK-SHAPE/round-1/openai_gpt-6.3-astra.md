BLOCKING: none

NON-BLOCKING:
- Smallest fix | Use pacman’s configured keyring for both fingerprint lookup and repair, keeping the fixed path only for discovery. The revision does only that. Dropping `--gpgdir` alone failed container case 3. [Maintainer’s request](https://github.com/QubesOS/qubes-core-agent-linux/pull/712#discussion_r4989163700).
- State ownership | `archlinux/PKGBUILD.install:396` owns the upgrade. Lines 409–414 discover the hidden files, 415–417 match fingerprints, 420–425 repair and report, and 427–429 release the mount. No duplicate filter or scheduling path.
- Existing helpers | Searched for `pacman-key`, `pacman-conf`, `GPGDir`, `keygrip`, `private-keys-v1.d` and mount helpers. `archlinux/PKGBUILD-keyring.install:2–3` populates only `qubesos-vm`. No existing helper or fixture performs this repair.
- Removals and tests | Delete nothing. Both skip conditions prevent unrelated keyring changes. No tests were added or modified. Container case 4 checks observable behaviour across two upgrades, not just guard execution.
- Behaviour beyond the bug | Keep the documented limitations. Cases 2 and 3 leave the replacement secret on disk outside ramfs. Case 2 also leaves the inactive default keyring trusting the published key. No configuration defaults, existing operators or other package hooks change.
- Evidence | The container script hash differs from the final script hash. I compared both files: only the explanatory comment at lines 407–408 differs. The executable code matches.

CHOICE: n/a

VERDICT: ship
