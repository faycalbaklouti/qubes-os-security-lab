BLOCKING: none

NON-BLOCKING:
- Smallest fix | On upgrade, re-sign the installed keyrings with a ramfs master key before removing the published key and its hidden file. The single 27-line hunk does only that.
- State ownership | `archlinux/PKGBUILD.install:396` owns the upgrade migration. Lines 408–411 check the filesystem and expose the underlying directory, 412–416 select matching fingerprints, 419–421 repair trust and remove the key, 422–424 report the result, and 427–429 release the mount. No second migration or scheduler exists.
- Existing helpers | I searched both trees for `pacman-key`, `populate_keyring`, `private-keys-v1`, `--with-keygrip`, `--output=fstype` and bind mounts. `archlinux/PKGBUILD.in:117–119` defines the ramfs layout. `archlinux/PKGBUILD-keyring.install:1–4` populates only the Qubes keyring. Neither provides the migration or a reusable fingerprint lookup. Keep the existing `pacman-key` operations.
- Deletions and tests | Delete nothing. The filesystem and fingerprint checks protect unrelated installations and keys. No tests changed. External cases 1, 2, 4 and 7 check unchanged state rather than merely reaching guards. Case 9 uses a stand-in for failed population and checks the subsequent recovery.
- Scope | No existing operators, defaults, installation paths or tests change. Population refreshes installed keyring trust and disables revoked keys, as `arm-patched5.log:47–56` shows. The migration matches every hidden key file with a corresponding fingerprint, rather than a fixed list of published fingerprints. The live results establish preservation of the tested hand-added repository key. Keep that distinction in the verification claims.

CHOICE: n/a

VERDICT: ship
