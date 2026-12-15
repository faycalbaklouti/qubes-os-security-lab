### Qubes OS release

R4.3 (qvm-create-windows-qube master 3da35c5)

### Brief summary

An attacker can put code into dom0 without any maintainer signing key if they control or spoof the GitHub repository that the qvm-create-windows-qube installer clones. Only users who install the tool with `install.sh` are affected. The installer checks only the signature of the 2019 root commit. That signature covers the 2019 commit, not the file the installer copies into dom0, so checking the printed key doesn't help. I tested it on Qubes OS 4.3.2: the installer printed "Good signature" and copied into dom0 a `qvm-create-windows-qube` with a line that an unsigned commit had added.

### Steps to reproduce

These steps follow my test, whose scripts are `prep-tpl.sh` and `run-install.sh` in the test record linked below.

1. Clone the default template. As root in the clone, put a copy of the repository with one unsigned commit on top of the signed history that changes `qvm-create-windows-qube`. Redirect https://github.com/ElliotKillick/qvm-create-windows-qube to that copy with a `url.<copy>.insteadOf` setting in `/etc/gitconfig`. This stands in for a compromised or spoofed repository.
2. Have `install.sh` use the clone as the template of its resources qube. My test did this with a wrapper that answers `qubes-prefs default_template`.
3. In dom0, as root: `RESOURCES_QUBE=res-main-tampered bash install.sh test-net`
4. Look at the first lines of `/usr/bin/qvm-create-windows-qube` in dom0.
5. Remove that file, the resources qube and the template clone.

### Expected behavior

`install.sh` refuses the unsigned commit, because the signature it asks the user to check should cover the code it copies into dom0.

### Actual behavior

`install.sh` shows a good signature made in 2019 with the key of Elliot Killick and exits 0. The file it installed in dom0 carries the added line. I renamed the marker tag in this excerpt, so the sha256 is that of the original file:

```
gpg: Signature made Sat Nov 30 07:48:44 2019 UTC
[...]
gpg: Good signature from "Elliot Killick <elliotkillick@zohomail.eu>" [unknown]
[...]
[+] Installation complete!
--- install.sh exit code: 0
[...]
--- after: /usr/bin/qvm-create-windows-qube sha256 f233e4e16ca3e8040b989026a8dd27eb216d00ddc5920b7d4199446e16e1432c, first 3 lines:
#!/bin/bash
# TEST-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

### Additional information

Proposed fix, with its end-to-end test in dom0: QubesOS/qvm-create-windows-qube#102. Test record and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/README.md

<details><summary>Installation with master at 3da35c5 (qube names and the marker tag replaced by neutral ones; usage text left out)</summary>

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
[... 63 lines of mido.sh usage text left out ...]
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

Raw log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/88e9672ac7b988d1306fef172418ff465e69eab3/proofs/QubesOS__qvm-create-windows-qube__102/install-base-tampered.log

</details>

Models used: finding by unknown, verification by Claude Opus 5.5, review by GPT 6.3 Astra and Gemini 4 Neon, text by Claude Opus 5.5.

Written with AI assistance.
