BLOCKING: none

NON-BLOCKING:
- The smallest fix is to verify the detached signature of the stage3 archive before extraction. The diff also switches both Gentoo checks to `sqv` and refreshes the expired keys. | Keep both changes. They implement the [Sequoia proposal](https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7706838373) without retaining a separate GnuPG import for Portage.
- `prepare-chroot-base` owns verification. Line 31 selects the keyring once. Lines 46 and 49 fetch and verify stage3; line 76 verifies a different archive, Portage. | Keep both calls. Neither repeats verification of the same input.
- I searched the repository for `sqv`, `gpg`, `verify`, `gentoo-release`, `DIGESTS` and test fixtures. No existing helper verifies these archives. `GPG_OPTS` at lines 18–19 still serves the optional mirror at lines 122 and 125. | Keep those definitions. No hunk, branch or test needs deletion. There are no new guard-only tests or changes to existing tests.
- Both checks now require `sqv` and follow its signature policy. The stage3 download requires `.asc` instead of `.DIGESTS`. The extraction guards, mirror defaults and Portage checksum check are unchanged. | Keep the executor-image dependency explicit. Without `sqv`, the build stops before extraction.

CHOICE: n/a
VERDICT: ship
