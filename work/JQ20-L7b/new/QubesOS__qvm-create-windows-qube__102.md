`install.sh` checks the GPG signature of the 2019 root commit only, then copies whatever `HEAD` the clone has into dom0. A clone with an unsigned commit on top of the signed history still prints "Good signature" and installs the modified `qvm-create-windows-qube` into dom0. This branch verifies `HEAD` itself. It also cleans up on errors and Ctrl-C: `install.sh` clears the resources qube's temporary NetVM, and `qvm-create-windows-qube` removes its temporary `qubes.Filecopy` allow rule.

Caveat: `git verify-commit HEAD` needs the current tip to be signed by a key in `maintainers.asc`. The current tip `3da35c5` passes with Marek's key; GitHub web-UI merges or keys outside `maintainers.asc` will fail. The NetVM cleanup trap is set only after `qvm-create` succeeds, so a re-run doesn't change an existing `windows-mgmt`.

### Tested

Tested end to end in dom0 of a bare-metal Qubes OS 4.3.2 system (Xen 4.19.6, QWT 4.3.0-1), running both scripts unchanged. That host has no internet access for qubes, so the clone came from local mirrors with the same signed commits: the genuine upstream history (tip `3da35c5`), and the same history plus one unsigned commit that adds a marker line to `qvm-create-windows-qube`. The redirect stands in for a compromised or spoofed repository.

| Run | `main` | This branch |
|---|---|---|
| `install.sh`, tip is an unsigned commit on top of the signed history | "Good signature" on the 2019 root commit; tampered `qvm-create-windows-qube` installed in dom0 `/usr/bin` | stops at `git verify-commit HEAD`, nothing copied to dom0 |
| `install.sh`, genuine tip `3da35c5` | | "Good signature" from Marek's key on `HEAD`, installs |
| `install.sh`, `git clone` fails, or Ctrl-C after the clone | resources qube keeps its NetVM | NetVM cleared |
| `qvm-create-windows-qube` (full Windows 11 + QWT install), the step after the temporary policy fails | `25-qvm-create-windows-qube-<pid>.policy` left in `/etc/qubes/policy.d` | removed |

What `main` installed into dom0 from the tampered clone:

```text
--- install.sh exit code: 0
--- after: /usr/bin/qvm-create-windows-qube sha256 f233e4e16ca3e8040b989026a8dd27eb216d00ddc5920b7d4199446e16e1432c, first 3 lines:
#!/bin/bash
# TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

This branch on the genuine tip:

```text
gpg: Good signature from "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" [unknown]
--- install.sh exit code: 0
```

The error path was forced by renaming `post/` in the resources qube, so the `qvm-copy-to-vm` step right after the policy is written fails. Ctrl-C during the later post steps (`optimize`, `spyless`, `run.bat`) only skips that step in both versions, because those lines end in `|| true`; the policy is then removed by the normal path.

Not covered: real GitHub as the clone source (no internet on the test host; the same commits came from local mirrors), R4.0 policy paths, and `install.sh` run as the dom0 user instead of root.

Full traces of all runs (including clone failure, Ctrl-C and the genuine-tip install) and the scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/README.md

<details><summary>install.sh, tampered tip: main</summary>

```text
=== install.sh base (2dad6b91f54e38fcce0b7276a554fe2e4568217c16b0a2593c431a9b2f826f63) mode=tampered resources qube=res-main-tampered 2026-12-12T15:54:49Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=res-main-tampered bash install.sh test-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating res-main-tampered...
[i] Increasing storage capacity of res-main-tampered...
[i] Temporarily enabling networking of res-main-tampered with test-net...
qvm-check: None of qubes: running
[i] Starting fedora-tpl...
[i] Installing package dependencies on fedora-tpl...
Updating and loading repositories:
Repositories loaded.
Package "genisoimage-1.1.11-63.fc44.x86_64" is already installed.
Package "datefudge-1.27-5.fc44.x86_64" is already installed.
Package "dash-0.5.13.6-1.fc44.x86_64" is already installed.

Nothing to do.
[i] Shutting down fedora-tpl...
[i] Starting res-main-tampered...
[i] Cloning qvm-create-windows-qube GitHub repository...
Cloning into 'qvm-create-windows-qube'...
[i] Please check for a "Good signature" from GPG (Verify it out-of-band if necessary)...
gpg: directory '/home/user/.gnupg' created
gpg: /home/user/.gnupg/trustdb.gpg: trustdb created
gpg: key F9B90D44F83DD5F2: public key "Elliot Killick <elliotkillick@zohomail.eu>" imported
gpg: key 9B8273F80AC219E6: public key "Frédéric Pierret (fepitre) <frederic@invisiblethingslab.com>" imported
gpg: key 063938BA42CFA724: 1 signature not checked due to a missing key
gpg: key 063938BA42CFA724: public key "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" imported
gpg: Total number processed: 3
gpg:               imported: 3
gpg: no ultimately trusted keys found
gpg: Signature made Sat Nov 30 07:48:44 2019 UTC
gpg:                using EDDSA key 018FB9DE6DFA13FB18FB5552F9B90D44F83DD5F2
gpg: Good signature from "Elliot Killick <elliotkillick@zohomail.eu>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 018F B9DE 6DFA 13FB 18FB  5552 F9B9 0D44 F83D D5F2
[i] Remember to download the desired version(s) of Windows using Mido in the res-main-tampered qube...
[... 63 lines of mido.sh usage text cut here; full log linked above ...]
[i] Shutting down res-main-tampered...
[i] Air gapping res-main-tampered...
[i] Copying qvm-create-windows-qube main program to Dom0...
[+] Installation complete!
--- install.sh exit code: 0
--- after: res-main-tampered netvm: ''  state: Running
--- after: /usr/bin/qvm-create-windows-qube sha256 f233e4e16ca3e8040b989026a8dd27eb216d00ddc5920b7d4199446e16e1432c, first 3 lines:
#!/bin/bash
# TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

</details>

<details><summary>install.sh, tampered tip: this branch</summary>

```text
=== install.sh pr (d4576d3e7a9267d709640d6015f7a45f31340ca100e05c9888b2ba00f59398fc) mode=tampered resources qube=res-pr-tampered 2026-12-12T15:55:53Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=res-pr-tampered bash install.sh test-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating res-pr-tampered...
[i] Increasing storage capacity of res-pr-tampered...
[i] Temporarily enabling networking of res-pr-tampered with test-net...
qvm-check: None of qubes: running
[i] Starting fedora-tpl...
[i] Installing package dependencies on fedora-tpl...
Updating and loading repositories:
Repositories loaded.
Package "genisoimage-1.1.11-63.fc44.x86_64" is already installed.
Package "datefudge-1.27-5.fc44.x86_64" is already installed.
Package "dash-0.5.13.6-1.fc44.x86_64" is already installed.

Nothing to do.
[i] Shutting down fedora-tpl...
[i] Starting res-pr-tampered...
[i] Cloning qvm-create-windows-qube GitHub repository...
Cloning into 'qvm-create-windows-qube'...
[i] Please check for a "Good signature" from GPG (Verify it out-of-band if necessary)...
gpg: directory '/home/user/.gnupg' created
gpg: /home/user/.gnupg/trustdb.gpg: trustdb created
gpg: key F9B90D44F83DD5F2: public key "Elliot Killick <elliotkillick@zohomail.eu>" imported
gpg: key 9B8273F80AC219E6: public key "Frédéric Pierret (fepitre) <frederic@invisiblethingslab.com>" imported
gpg: key 063938BA42CFA724: 1 signature not checked due to a missing key
gpg: key 063938BA42CFA724: public key "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" imported
gpg: Total number processed: 3
gpg:               imported: 3
gpg: no ultimately trusted keys found
[!] An unexpected error has occurred! Exiting...
--- install.sh exit code: 1
--- after: res-pr-tampered netvm: ''  state: Running
--- after: /usr/bin/qvm-create-windows-qube: not installed
```

</details>

<details><summary>qvm-create-windows-qube, error after the policy is written: main and this branch</summary>

`main`:

```text
=== qvm-create-windows-qube base error path (edda09bee06a10244a9429f872f4252650bd44cf6f88e31fc43d5ab42d50cf01) 2026-12-12T18:29:12Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: 0 qvm-create-windows-qube policy files in /etc/qubes/policy.d
--- in winmgmt-test: mv ~/qvm-create-windows-qube/post ~/qvm-create-windows-qube/post.l7b-off (makes the copy step fail)
LICENSE
README.md
install.sh
logo.png
maintainers.asc
post.l7b-off
qvm-create-windows-qube
tools
windows
--- dom0 (as user)$ RESOURCES_QUBE=winmgmt-test qvm-create-windows-qube -o -y -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml win-err-main
[i] Preparing Windows media for automatic installation...
[i] Starting creation of win-err-main
[i] Starting first part of Windows installation process...
[i] Starting second part of Windows installation process...
[i] Preparing Qubes Windows Tools for automatic installation...
[i] Installing Qubes Windows Tools...
[!] An unexpected error has occurred! Exiting...
--- script exit code: 1
--- after: qvm-create-windows-qube policy files in /etc/qubes/policy.d:
-rw-r--r-- 1 root root    72 Dec 12 18:52 25-qvm-create-windows-qube-1665730.policy
    /etc/qubes/policy.d/25-qvm-create-windows-qube-1665730.policy: qubes.Filecopy        *           winmgmt-test win-err-main allow
--- removed leftover /etc/qubes/policy.d/25-qvm-create-windows-qube-1665730.policy after recording it
LICENSE
README.md
install.sh
logo.png
maintainers.asc
post
qvm-create-windows-qube
tools
windows
--- restored post/, removed qube win-err-main; done 18:52:28
```

This branch:

```text
=== qvm-create-windows-qube pr error path (de48bd6fc707d0413d325dff598cd813c0c7abb79a43e232881c242efbcbf90a) 2026-12-12T18:52:28Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: 0 qvm-create-windows-qube policy files in /etc/qubes/policy.d
--- in winmgmt-test: mv ~/qvm-create-windows-qube/post ~/qvm-create-windows-qube/post.l7b-off (makes the copy step fail)
LICENSE
README.md
install.sh
logo.png
maintainers.asc
post.l7b-off
qvm-create-windows-qube
tools
windows
--- dom0 (as user)$ RESOURCES_QUBE=winmgmt-test qvm-create-windows-qube -o -y -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml win-err-pr
[i] Preparing Windows media for automatic installation...
[i] Starting creation of win-err-pr
[i] Starting first part of Windows installation process...
[i] Starting second part of Windows installation process...
[i] Preparing Qubes Windows Tools for automatic installation...
[i] Installing Qubes Windows Tools...
[!] An unexpected error has occurred! Exiting...
--- script exit code: 1
--- after: qvm-create-windows-qube policy files in /etc/qubes/policy.d:
    none
LICENSE
README.md
install.sh
logo.png
maintainers.asc
post
qvm-create-windows-qube
tools
windows
--- restored post/, removed qube win-err-pr; done 19:15:07
```

</details>

Fixes QubesOS/qubes-issues#11392

Written with AI assistance.
