### Qubes OS release

R4.3 (qvm-create-windows-qube master 3da35c5)

### Brief summary

An attacker can put code into dom0 without any maintainer signing key if they control or spoof the GitHub repository that the qvm-create-windows-qube installer clones. Only users who install the tool with `install.sh` are affected. The installer checks the signature of the 2019 root commit, which doesn't cover the version it installs, so checking the printed key doesn't help. I reproduced the attack on Qubes OS 4.3.2: the installer printed "Good signature" and copied the modified script into dom0.

### Steps to reproduce

Use a test system where qvm-create-windows-qube isn't installed yet, because the last step removes it. The setup scripts of my test (`prep-tpl.sh`, `run-install.sh`) are in the test record linked below.

1. Create a throwaway net qube named `test-net`.
2. Clone the default template.
3. As root in the clone, put a bare copy of the repository under `/opt`, with one unsigned commit on top of the signed history that changes the main script. `/opt` is on the root filesystem, so the resources qube sees it. Then let git read it with `git config --system --add safe.directory '*'`.
4. As root in the clone, redirect the GitHub URL to that copy with `git config --system url.file:///opt/COPY.git.insteadOf https://github.com/ElliotKillick/qvm-create-windows-qube`, and shut the clone down. This stands in for a compromised or spoofed repository.
5. Make `install.sh` use the clone for its resources qube. My test answered `qubes-prefs default_template` with the clone through a wrapper in `PATH`.
6. In dom0, as root: `RESOURCES_QUBE=res-tampered bash install.sh test-net`
7. Look at the first lines of `/usr/bin/qvm-create-windows-qube` in dom0.
8. Remove that file, the qube `res-tampered`, the template clone and `test-net`.

### Expected behavior

`install.sh` should refuse to install the unsigned commit. It asks the user to check for a "Good signature" from GPG, and that signature should cover the code it copies into dom0.

### Actual behavior

`install.sh` shows a good signature that Elliot Killick made in 2019 and exits 0. The script it installed in dom0 then starts with the added line:

```
gpg: Signature made Sat Nov 30 07:48:44 2019 UTC
[...]
gpg: Good signature from "Elliot Killick <elliotkillick@zohomail.eu>" [unknown]
[...]
[+] Installation complete!
--- install.sh exit code: 0
[...]
#!/bin/bash
# TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

### Additional information

Proposed fix, with its end-to-end test in dom0: QubesOS/qvm-create-windows-qube#102. Test record and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/README.md

<details><summary>Installation with master at 3da35c5 (qube names and the marker tag replaced by neutral ones, so the sha256 in it is of the file before that replacement; usage text left out)</summary>

```text
=== install.sh base (2dad6b91f54e38fcce0b7276a554fe2e4568217c16b0a2593c431a9b2f826f63) mode=tampered resources qube=res-tampered 2026-12-12T15:54:49Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=res-tampered bash install.sh test-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating res-tampered...
[i] Increasing storage capacity of res-tampered...
[i] Temporarily enabling networking of res-tampered with test-net...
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
[i] Starting res-tampered...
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
[i] Remember to download the desired version(s) of Windows using Mido in the res-tampered qube...
[... 63 lines of mido.sh usage text left out ...]
[i] Shutting down res-tampered...
[i] Air gapping res-tampered...
[i] Copying qvm-create-windows-qube main program to Dom0...
[+] Installation complete!
--- install.sh exit code: 0
--- after: res-tampered netvm: ''  state: Running
--- after: /usr/bin/qvm-create-windows-qube sha256 f233e4e16ca3e8040b989026a8dd27eb216d00ddc5920b7d4199446e16e1432c, first 3 lines:
#!/bin/bash
# TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/install-base-tampered.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
