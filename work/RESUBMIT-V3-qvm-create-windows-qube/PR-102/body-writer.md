Someone who controls the GitHub repository that `install.sh` clones, but holds no maintainer signing key, can get their code into dom0. The installer copies `qvm-create-windows-qube` from the clone's HEAD into dom0's `/usr/bin`, and users then run it there to create Windows qubes. On Qubes OS 4.3.2, `install.sh` from `master` printed "Good signature" and then copied the program from an unsigned commit into dom0. That commit sat on top of the signed history. This affects users who install or reinstall with `install.sh`, as the README's install and update steps say.

The cause is that `install.sh` runs `git verify-commit` on the root commit from 2019, not on HEAD. Every HEAD that has that history passes, and the "Good signature" line is the same for all of them. So the out-of-band key check that the installer asks for can't catch a tampered HEAD.

This change verifies HEAD instead. If the tip is unsigned, or signed with a key that isn't in `maintainers.asc`, the installation now stops before anything is copied to dom0. The key that gpg prints is now the one that signed the commit being installed.

From now on, the tip of `master` has to be signed by a key in `maintainers.asc`, or the installation stops. That means merges have to be signed locally. A merge made in GitHub's web interface fails, as this repository's own web merge `f542537` does. The current tip `3da35c5` passes. The keys still come from the same clone, so someone who controls the repository can add their own key and sign HEAD with it. gpg then prints that key, and that key is the one the user is asked to verify out of band.

<details><summary><strong>Testing and verification</strong></summary>

I ran `install.sh` unchanged, as root in dom0 of a bare-metal Qubes OS 4.3.2 system, once with a Fedora 44 and once with a Debian 13 default template. The test host has no internet for qubes, so the clone came from local mirrors: one of upstream, and one with an extra unsigned commit that changes `qvm-create-windows-qube`. With the tampered mirror, `master` printed "Good signature" for the 2019 commit and installed the tampered program, while this branch stopped at the check and installed nothing. With the fix reverted, the result was the same as on `master`. With the upstream mirror, this branch showed Marek's signature on `3da35c5` and installed a program byte-identical to upstream's, and a real GitHub clone passes the new check too (I checked that outside Qubes OS). I didn't test a full installation cloning from GitHub, creating a Windows qube with the installed program, or starting `install.sh` with `sudo` as the dom0 user. All logs and scripts: PROOF_URL

</details>

<details><summary>Before, master, tampered clone</summary>

```text
dom0# RESOURCES_QUBE=windows-mgmt bash install.sh test-net
gpg: Signature made Sat Nov 30 07:48:44 2019 UTC
gpg: Good signature from "Elliot Killick <elliotkillick@zohomail.eu>" [unknown]
[+] Installation complete!
--- install.sh exit code: 0
--- /usr/bin/qvm-create-windows-qube, first 2 lines:
#!/bin/bash
# TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

</details>

<details><summary>After, this branch, tampered clone (Fedora 44; Debian 13 gives the same lines)</summary>

```text
dom0# RESOURCES_QUBE=windows-mgmt bash install.sh test-net
[i] Please check for a "Good signature" from GPG (Verify it out-of-band if necessary)...
gpg: Total number processed: 3
[!] An unexpected error has occurred! Exiting...
--- install.sh exit code: 1
--- /usr/bin/qvm-create-windows-qube: not written
```

</details>

<details><summary>Normal use, this branch, upstream clone (Fedora 44; Debian 13 gives the same lines)</summary>

```text
dom0# RESOURCES_QUBE=windows-mgmt bash install.sh test-net
gpg: Signature made Fri Dec 11 12:46:12 2026 UTC
gpg: Good signature from "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" [unknown]
[+] Installation complete!
--- install.sh exit code: 0
--- /usr/bin/qvm-create-windows-qube sha256 edda09bee06a... (upstream file at 3da35c5: edda09bee06a...)
```

</details>

Fixes QubesOS/qubes-issues#11392
