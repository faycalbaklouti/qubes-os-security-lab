BLOCKING: none

NON-BLOCKING:
- The smallest fix is to verify the detached signature against the exact stage3 tarball before extraction. The diff does only that. | Keep both changed lines in `prepare-chroot-base:47,50`, including the directory prefixes. The supplied B6 and B7 results show why bare filenames are unsafe.
- The top-level stage3 block in `prepare-chroot-base:35-60` owns verification. Line 47 downloads the pair, line 50 verifies it once, and line 57 extracts the same file. | No duplicate computation, filtering or scheduling to remove.
- The supplied repository search for `gpg`, `DIGESTS`, `sha512sum` and `md5sum` shows the existing keyring options at `prepare-chroot-base:18-19` and detached verification at lines 77 and 126. | Keep the existing idiom. No shared verification helper or unit-test fixture is evident.
- No remaining hunk, branch or test warrants deletion. The obsolete checksum pipeline and directory changes are already gone. | No tests changed. The supplied regression runs check whether extraction occurred, rather than merely reaching a guard.
- Mirrors must now provide `.asc` instead of `.DIGESTS`. Signature failures replace the separate checksum diagnostic. No unrelated operators, defaults or existing tests change. | Keep this scope. The reported Portage and fresh-container failures also occur on the base.

CHOICE: n/a

VERDICT: ship
