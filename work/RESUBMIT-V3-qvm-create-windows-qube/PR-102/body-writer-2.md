Someone who controls the GitHub repository that `install.sh` clones, but holds no maintainer signing key, can get their code into dom0. The installer copies `qvm-create-windows-qube` from the clone's HEAD into dom0's `/usr/bin`, and users then run it in dom0 to create Windows qubes. On Qubes OS 4.3.2, I saw `install.sh` from `master` print "Good signature" and then install the program from an unsigned commit added on top of the signed history. This affects users who install or update the tool with `install.sh`, as the README describes.

The cause is that `install.sh` runs `git verify-commit` on the repository's root commit from 2019, not on HEAD. Every HEAD with that history passes, and the "Good signature" line is the same for all of them. So the out-of-band key check that the installer asks for can't catch a tampered HEAD.

This change verifies HEAD instead. If the tip is unsigned, or signed with a key that isn't in `maintainers.asc`, the installation now stops before anything is copied to dom0. The key gpg prints is then the one that signed the commit being installed.

Because of this, the tip of `master` must be signed by a key in `maintainers.asc`. A merge made in GitHub's web interface would stop the installation, as the web merge `f542537` does with "Can't check signature: No public key". The current tip `3da35c5` passes. The keys still come from `maintainers.asc` in the same clone, so someone who controls the repository can add their own key there. The check then passes and gpg prints that key, which is the key the user is asked to verify out of band.

<details><summary><strong>Testing and verification</strong></summary>

I ran `install.sh` unchanged, as root, in dom0 of a bare-metal Qubes OS 4.3.2 system, with a Fedora 44 and a Debian 13 default template. The test host has no internet for qubes, so the clone came from local mirrors: the upstream history, and the same history plus one unsigned commit. With that tampered mirror, `master` installed the tampered program. This branch stopped at the check and installed nothing, with both templates, and reverting the fix brought back the `master` behaviour. With the upstream mirror, this branch showed Marek's signature on `3da35c5` and installed a program byte-identical to upstream's. I didn't test a full installation cloning from GitHub, creating a Windows qube, or starting `install.sh` with `sudo`. All logs and scripts are on the proof page: PROOF_URL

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
