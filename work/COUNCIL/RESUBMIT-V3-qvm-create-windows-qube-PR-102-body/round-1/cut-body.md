An attacker who controls the GitHub repository the installer clones can get their code into dom0 without a maintainer signing key. The installer copies `qvm-create-windows-qube` from the clone's HEAD into dom0's `/usr/bin`, and users then run it in dom0 to create Windows qubes. On Qubes OS 4.3.2, `install.sh` from `master` printed "Good signature" and installed the program from an unsigned commit atop the signed history. This affects users who install or update the tool with `install.sh`, as the README describes.

`install.sh` runs `git verify-commit` on the 2019 root commit, not on HEAD. Every HEAD with that history passes, and the "Good signature" line is the same for all of them. The installer's out-of-band key check therefore can't catch a tampered HEAD.

The installer now verifies HEAD and stops before copying anything to dom0 if HEAD is unsigned or signed with a key outside `maintainers.asc`. gpg now prints the key that signed the installed commit.

The tip of `master` must therefore be signed by a key in `maintainers.asc`. GitHub web merges stop installation, as `f542537` does with "Can't check signature: No public key". The current tip `3da35c5` passes. Because `maintainers.asc` comes from the same clone, an attacker controlling the repository can add their own key and sign HEAD with it. The check passes, and gpg prints that key for the user to verify out of band.

<details><summary><strong>Testing and verification</strong></summary>

I ran `install.sh` unchanged as root in bare-metal Qubes OS 4.3.2 dom0 with Fedora 44 and Debian 13 as default templates. The qubes had no internet access, so I used local mirrors of upstream with and without one extra unsigned commit. With the tampered mirror, `master` installed the modified program. This branch stopped at the check and installed nothing with either template. Reverting the fix restored `master`'s behaviour. With the upstream mirror, this branch showed Marek's signature on `3da35c5` and installed an exact copy of the upstream program. I didn't test a full installation cloning from GitHub, creating a Windows qube, or starting `install.sh` with `sudo`. All logs and scripts are on the proof page: PROOF_URL

</details>

<details><summary>Before: master, tampered clone (Fedora 44)</summary>

```text
dom0# RESOURCES_QUBE=windows-mgmt bash install.sh test-net
gpg: Signature made Sat Nov 30 07:48:44 2019 UTC
gpg: Good signature from "Elliot Killick <elliotkillick@zohomail.eu>" [unknown]
[+] Installation complete!
--- install.sh exit code: 0
--- after: install.sh wrote /usr/bin/qvm-create-windows-qube, sha256 f54dd83e... (upstream file at 3da35c5: edda09be...); first 2 lines:
#!/bin/bash
# TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

</details>

<details><summary>After: this branch, tampered clone (Fedora 44; Debian 13 gives the same result)</summary>

```text
dom0# RESOURCES_QUBE=windows-mgmt bash install.sh test-net
[i] Please check for a "Good signature" from GPG (Verify it out-of-band if necessary)...
gpg: Total number processed: 3
[!] An unexpected error has occurred! Exiting...
--- install.sh exit code: 1
--- after: install.sh wrote no /usr/bin/qvm-create-windows-qube
```

</details>

<details><summary>Normal use: this branch, upstream clone (Fedora 44; Debian 13 gives the same result)</summary>

```text
dom0# RESOURCES_QUBE=windows-mgmt bash install.sh test-net
gpg: Signature made Fri Dec 11 12:46:12 2026 UTC
gpg: Good signature from "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" [unknown]
[+] Installation complete!
--- install.sh exit code: 0
--- after: install.sh wrote /usr/bin/qvm-create-windows-qube, sha256 edda09be... (upstream file at 3da35c5: edda09be...)
```

</details>

Fixes QubesOS/qubes-issues#11392

Written with AI assistance: AI models found the bug, wrote the patch and this text, and ran the tests on bare-metal Qubes OS 4.3.2 and on a Linux host, with nothing checked by hand.
