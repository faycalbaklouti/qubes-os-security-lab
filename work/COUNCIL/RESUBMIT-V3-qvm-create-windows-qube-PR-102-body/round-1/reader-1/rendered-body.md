An attacker who controls the GitHub repository the installer clones can get their code into dom0 without a maintainer signing key. The installer copies `qvm-create-windows-qube` from the clone's HEAD into dom0's `/usr/bin`, and users then run it in dom0 to create Windows qubes. On Qubes OS 4.3.2, `install.sh` from `master` printed "Good signature" and installed the program from an unsigned commit atop the signed history. This affects users who install or update the tool with `install.sh`, as the README describes.

`install.sh` runs `git verify-commit` on the 2019 root commit, not on HEAD. Every HEAD with that history passes, and the "Good signature" line is the same for all of them. The installer's out-of-band key check therefore can't catch a tampered HEAD.

The installer now verifies HEAD and stops before copying anything to dom0 if HEAD is unsigned or signed with a key outside `maintainers.asc`. gpg now prints the key that signed the installed commit.

The tip of `master` must therefore be signed by a key in `maintainers.asc`. GitHub web merges stop installation, as `f542537` does with "Can't check signature: No public key". The current tip `3da35c5` passes. Because `maintainers.asc` comes from the same clone, an attacker controlling the repository can add their own key and sign HEAD with it. The check passes, and gpg prints that key for the user to verify out of band.

[collapsed: Testing and verification]

[collapsed: Before: master, tampered clone (Fedora 44)]

[collapsed: After: this branch, tampered clone (Fedora 44; Debian 13 gives the same result)]

[collapsed: Normal use: this branch, upstream clone (Fedora 44; Debian 13 gives the same result)]

Fixes QubesOS/qubes-issues#11392

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and on a Linux host, with nothing checked by hand.
