<details><summary>install.sh, tampered tip: main</summary>

```text
=== install.sh base (2dad6b91f54e38fcce0b7276a554fe2e4568217c16b0a2593c431a9b2f826f63) mode=tampered resources qube=e2e-l7-r102basetampered 2026-12-12T15:54:49Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=e2e-l7-r102basetampered bash install.sh e2e-l7-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating e2e-l7-r102basetampered...
[i] Increasing storage capacity of e2e-l7-r102basetampered...
[i] Temporarily enabling networking of e2e-l7-r102basetampered with e2e-l7-net...
qvm-check: None of qubes: running
[i] Starting e2e-l7-tpl...
[i] Installing package dependencies on e2e-l7-tpl...
Updating and loading repositories:
Repositories loaded.
Package "genisoimage-1.1.11-63.fc44.x86_64" is already installed.
Package "datefudge-1.27-5.fc44.x86_64" is already installed.
Package "dash-0.5.13.6-1.fc44.x86_64" is already installed.

Nothing to do.
[i] Shutting down e2e-l7-tpl...
[i] Starting e2e-l7-r102basetampered...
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
[i] Remember to download the desired version(s) of Windows using Mido in the e2e-l7-r102basetampered qube...
Mido - The Secure Microsoft Windows Downloader

Usage: /home/user/qvm-create-windows-qube/windows/isos/mido.sh <windows_media>...

Download specified list of Windows media.

Specify "all", or one or more of the following Windows media:
  win7x64-ultimate
  win81x64
  win10x64
  win11x64
  win81x64-enterprise-eval
  win10x64-enterprise-eval
  win11x64-enterprise-eval
  win10x64-enterprise-ltsc-eval (most secure)
  win2008r2
  win2012r2-eval
  win2016-eval
  win2019-eval
  win2022-eval

Each ISO download takes between 3 - 7 GiBs (average: 5 GiBs).

Updates
-------
All the downloads provided here are the most up-to-date releases that Microsoft 
provides. This is ensured by programmatically checking Microsoft's official 
download pages to get the latest download link. In other cases, the Windows 
version in question is no longer supported by Microsoft meaning a direct 
download link (stored in Mido) will always point to the most up-to-date release.

Remember to update Windows to the latest patch level after installation.

Overuse
-------
Newer consumer versions of Windows including win81x64, win10x64, and win11x64 
are downloaded through Microsoft's gated download web interface. Do not overuse 
this interface. Microsoft may be quick to do ~24 hour IP address bans after 
only a few download requests (especially if they are done in quick succession). 
Being temporarily banned from one of these downloads (e.g. win11x64) doesn't 
cause you to be banned from any of the other downloads provided through this 
interface.

Privacy Preserving Technologies
-------------------------------
The aforementioned Microsoft gated download web interface is currently blocking 
Tor (and similar technologies). They say this is to prevent people in 
restricted regions from downloading certain Windows media they shouldn't have 
access to. This is fine by most standards because Tor is too slow for large 
downloads anyway and we have checksum verification for security.

Language
--------
All the downloads provided here are for English (United States). This helps to 
great simplify maintenance and minimize the user's fingerprint. If another 
language is desired then that can easily be configured in Windows once it's 
installed.

Architecture
------------
All the downloads provided here are for x86-64 (x64). This is the only 
architecture Microsoft ships Windows Server in. Also, the only architecture 
Qubes OS supports.
[i] Shutting down e2e-l7-r102basetampered...
[i] Air gapping e2e-l7-r102basetampered...
[i] Copying qvm-create-windows-qube main program to Dom0...
[+] Installation complete!
--- install.sh exit code: 0
--- after: e2e-l7-r102basetampered netvm: ''  state: Running
--- after: /usr/bin/qvm-create-windows-qube sha256 f233e4e16ca3e8040b989026a8dd27eb216d00ddc5920b7d4199446e16e1432c, first 3 lines:
#!/bin/bash
# E2E-L7B-TAMPERED: this line was added by an unsigned commit on top of the signed history
```

</details>

<details><summary>install.sh, tampered tip: this branch</summary>

```text
=== install.sh pr (d4576d3e7a9267d709640d6015f7a45f31340ca100e05c9888b2ba00f59398fc) mode=tampered resources qube=e2e-l7-r102prtampered 2026-12-12T15:55:53Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=e2e-l7-r102prtampered bash install.sh e2e-l7-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating e2e-l7-r102prtampered...
[i] Increasing storage capacity of e2e-l7-r102prtampered...
[i] Temporarily enabling networking of e2e-l7-r102prtampered with e2e-l7-net...
qvm-check: None of qubes: running
[i] Starting e2e-l7-tpl...
[i] Installing package dependencies on e2e-l7-tpl...
Updating and loading repositories:
Repositories loaded.
Package "genisoimage-1.1.11-63.fc44.x86_64" is already installed.
Package "datefudge-1.27-5.fc44.x86_64" is already installed.
Package "dash-0.5.13.6-1.fc44.x86_64" is already installed.

Nothing to do.
[i] Shutting down e2e-l7-tpl...
[i] Starting e2e-l7-r102prtampered...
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
--- after: e2e-l7-r102prtampered netvm: ''  state: Running
--- after: /usr/bin/qvm-create-windows-qube: not installed
```

</details>

<details><summary>install.sh, genuine tip (regression): this branch</summary>

```text
=== install.sh pr (d4576d3e7a9267d709640d6015f7a45f31340ca100e05c9888b2ba00f59398fc) mode=real resources qube=e2e-l7-r102prreal 2026-12-12T15:56:37Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=e2e-l7-r102prreal bash install.sh e2e-l7-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating e2e-l7-r102prreal...
[i] Increasing storage capacity of e2e-l7-r102prreal...
[i] Temporarily enabling networking of e2e-l7-r102prreal with e2e-l7-net...
qvm-check: None of qubes: running
[i] Starting e2e-l7-tpl...
[i] Installing package dependencies on e2e-l7-tpl...
Updating and loading repositories:
Repositories loaded.
Package "genisoimage-1.1.11-63.fc44.x86_64" is already installed.
Package "datefudge-1.27-5.fc44.x86_64" is already installed.
Package "dash-0.5.13.6-1.fc44.x86_64" is already installed.

Nothing to do.
[i] Shutting down e2e-l7-tpl...
[i] Starting e2e-l7-r102prreal...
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
gpg: Signature made Fri Dec 11 12:46:12 2026 UTC
gpg:                using RSA key 0064428F455451B3EBE78A7F063938BA42CFA724
gpg: Good signature from "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 0064 428F 4554 51B3 EBE7  8A7F 0639 38BA 42CF A724
[i] Remember to download the desired version(s) of Windows using Mido in the e2e-l7-r102prreal qube...
Mido - The Secure Microsoft Windows Downloader

Usage: /home/user/qvm-create-windows-qube/windows/isos/mido.sh <windows_media>...

Download specified list of Windows media.

Specify "all", or one or more of the following Windows media:
  win7x64-ultimate
  win81x64
  win10x64
  win11x64
  win81x64-enterprise-eval
  win10x64-enterprise-eval
  win11x64-enterprise-eval
  win10x64-enterprise-ltsc-eval (most secure)
  win2008r2
  win2012r2-eval
  win2016-eval
  win2019-eval
  win2022-eval

Each ISO download takes between 3 - 7 GiBs (average: 5 GiBs).

Updates
-------
All the downloads provided here are the most up-to-date releases that Microsoft 
provides. This is ensured by programmatically checking Microsoft's official 
download pages to get the latest download link. In other cases, the Windows 
version in question is no longer supported by Microsoft meaning a direct 
download link (stored in Mido) will always point to the most up-to-date release.

Remember to update Windows to the latest patch level after installation.

Overuse
-------
Newer consumer versions of Windows including win81x64, win10x64, and win11x64 
are downloaded through Microsoft's gated download web interface. Do not overuse 
this interface. Microsoft may be quick to do ~24 hour IP address bans after 
only a few download requests (especially if they are done in quick succession). 
Being temporarily banned from one of these downloads (e.g. win11x64) doesn't 
cause you to be banned from any of the other downloads provided through this 
interface.

Privacy Preserving Technologies
-------------------------------
The aforementioned Microsoft gated download web interface is currently blocking 
Tor (and similar technologies). They say this is to prevent people in 
restricted regions from downloading certain Windows media they shouldn't have 
access to. This is fine by most standards because Tor is too slow for large 
downloads anyway and we have checksum verification for security.

Language
--------
All the downloads provided here are for English (United States). This helps to 
great simplify maintenance and minimize the user's fingerprint. If another 
language is desired then that can easily be configured in Windows once it's 
installed.

Architecture
------------
All the downloads provided here are for x86-64 (x64). This is the only 
architecture Microsoft ships Windows Server in. Also, the only architecture 
Qubes OS supports.
[i] Shutting down e2e-l7-r102prreal...
[i] Air gapping e2e-l7-r102prreal...
[i] Copying qvm-create-windows-qube main program to Dom0...
[+] Installation complete!
--- install.sh exit code: 0
--- after: e2e-l7-r102prreal netvm: ''  state: Running
--- after: /usr/bin/qvm-create-windows-qube sha256 edda09bee06a10244a9429f872f4252650bd44cf6f88e31fc43d5ab42d50cf01, first 3 lines:
#!/bin/bash

# Copyright (C) 2023 Elliot Killick <contact@elliotkillick.com>
```

</details>

<details><summary>install.sh, git clone fails: main</summary>

```text
=== install.sh base (2dad6b91f54e38fcce0b7276a554fe2e4568217c16b0a2593c431a9b2f826f63) mode=clonefail resources qube=e2e-l7-r102baseclonefail 2026-12-12T15:57:33Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=e2e-l7-r102baseclonefail bash install.sh e2e-l7-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating e2e-l7-r102baseclonefail...
[i] Increasing storage capacity of e2e-l7-r102baseclonefail...
[i] Temporarily enabling networking of e2e-l7-r102baseclonefail with e2e-l7-net...
qvm-check: None of qubes: running
[i] Starting e2e-l7-tpl...
[i] Installing package dependencies on e2e-l7-tpl...
Updating and loading repositories:
Repositories loaded.
Package "genisoimage-1.1.11-63.fc44.x86_64" is already installed.
Package "datefudge-1.27-5.fc44.x86_64" is already installed.
Package "dash-0.5.13.6-1.fc44.x86_64" is already installed.

Nothing to do.
[i] Shutting down e2e-l7-tpl...
[i] Starting e2e-l7-r102baseclonefail...
[i] Cloning qvm-create-windows-qube GitHub repository...
Cloning into 'qvm-create-windows-qube'...
fatal: '/opt/l7b/missing.git' does not appear to be a git repository
fatal: Could not read from remote repository.

Please make sure you have the correct access rights
and the repository exists.
[!] An unexpected error has occurred! Exiting...
--- install.sh exit code: 128
--- after: e2e-l7-r102baseclonefail netvm: 'e2e-l7-net'  state: Running
--- after: /usr/bin/qvm-create-windows-qube: not installed
```

</details>

<details><summary>install.sh, git clone fails: this branch</summary>

```text
=== install.sh pr (d4576d3e7a9267d709640d6015f7a45f31340ca100e05c9888b2ba00f59398fc) mode=clonefail resources qube=e2e-l7-r102prclonefail 2026-12-12T15:58:18Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=e2e-l7-r102prclonefail bash install.sh e2e-l7-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating e2e-l7-r102prclonefail...
[i] Increasing storage capacity of e2e-l7-r102prclonefail...
[i] Temporarily enabling networking of e2e-l7-r102prclonefail with e2e-l7-net...
qvm-check: None of qubes: running
[i] Starting e2e-l7-tpl...
[i] Installing package dependencies on e2e-l7-tpl...
Updating and loading repositories:
Repositories loaded.
Package "genisoimage-1.1.11-63.fc44.x86_64" is already installed.
Package "datefudge-1.27-5.fc44.x86_64" is already installed.
Package "dash-0.5.13.6-1.fc44.x86_64" is already installed.

Nothing to do.
[i] Shutting down e2e-l7-tpl...
[i] Starting e2e-l7-r102prclonefail...
[i] Cloning qvm-create-windows-qube GitHub repository...
Cloning into 'qvm-create-windows-qube'...
fatal: '/opt/l7b/missing.git' does not appear to be a git repository
fatal: Could not read from remote repository.

Please make sure you have the correct access rights
and the repository exists.
[!] An unexpected error has occurred! Exiting...
--- install.sh exit code: 128
--- after: e2e-l7-r102prclonefail netvm: ''  state: Running
--- after: /usr/bin/qvm-create-windows-qube: not installed
```

</details>

<details><summary>install.sh, Ctrl-C after the clone: main</summary>

```text
=== install.sh base (2dad6b91f54e38fcce0b7276a554fe2e4568217c16b0a2593c431a9b2f826f63) mode=ctrlc resources qube=e2e-l7-r102basectrlc 2026-12-12T16:10:22Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=e2e-l7-r102basectrlc bash install.sh e2e-l7-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating e2e-l7-r102basectrlc...
[i] Increasing storage capacity of e2e-l7-r102basectrlc...
[i] Temporarily enabling networking of e2e-l7-r102basectrlc with e2e-l7-net...
qvm-check: None of qubes: running
[i] Starting e2e-l7-tpl...
[i] Installing package dependencies on e2e-l7-tpl...
Updating and loading repositories:
Repositories loaded.
Nothing to do.
Package "genisoimage-1.1.11-63.fc44.x86_64" is already installed.
Package "datefudge-1.27-5.fc44.x86_64" is already installed.
Package "dash-0.5.13.6-1.fc44.x86_64" is already installed.

[i] Shutting down e2e-l7-tpl...
[i] Starting e2e-l7-r102basectrlc...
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
[i] Remember to download the desired version(s) of Windows using Mido in the e2e-l7-r102basectrlc qube...
Mido - The Secure Microsoft Windows Downloader

Usage: /home/user/qvm-create-windows-qube/windows/isos/mido.sh <windows_media>...

Download specified list of Windows media.

Specify "all", or one or more of the following Windows media:
  win7x64-ultimate
  win81x64
  win10x64
  win11x64
  win81x64-enterprise-eval
  win10x64-enterprise-eval
  win11x64-enterprise-eval
  win10x64-enterprise-ltsc-eval (most secure)
  win2008r2
  win2012r2-eval
  win2016-eval
  win2019-eval
  win2022-eval

Each ISO download takes between 3 - 7 GiBs (average: 5 GiBs).

Updates
-------
All the downloads provided here are the most up-to-date releases that Microsoft 
provides. This is ensured by programmatically checking Microsoft's official 
download pages to get the latest download link. In other cases, the Windows 
version in question is no longer supported by Microsoft meaning a direct 
download link (stored in Mido) will always point to the most up-to-date release.

Remember to update Windows to the latest patch level after installation.

Overuse
-------
Newer consumer versions of Windows including win81x64, win10x64, and win11x64 
are downloaded through Microsoft's gated download web interface. Do not overuse 
this interface. Microsoft may be quick to do ~24 hour IP address bans after 
only a few download requests (especially if they are done in quick succession). 
Being temporarily banned from one of these downloads (e.g. win11x64) doesn't 
cause you to be banned from any of the other downloads provided through this 
interface.

Privacy Preserving Technologies
-------------------------------
The aforementioned Microsoft gated download web interface is currently blocking 
Tor (and similar technologies). They say this is to prevent people in 
restricted regions from downloading certain Windows media they shouldn't have 
access to. This is fine by most standards because Tor is too slow for large 
downloads anyway and we have checksum verification for security.

Language
--------
All the downloads provided here are for English (United States). This helps to 
great simplify maintenance and minimize the user's fingerprint. If another 
language is desired then that can easily be configured in Windows once it's 
installed.

Architecture
------------
All the downloads provided here are for x86-64 (x64). This is the only 
architecture Microsoft ships Windows Server in. Also, the only architecture 
Qubes OS supports.
[i] Shutting down e2e-l7-r102basectrlc...
--- 16:10:52 sending SIGINT to the install.sh process group (as Ctrl-C in a terminal does)
Traceback (most recent call last):
  File "/usr/bin/qvm-shutdown", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py", line 113, in main
    loop.run_until_complete(asyncio.wait_for(
    ~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^
        qubesadmin.events.utils.wait_for_domain_shutdown(
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
            this_round_domains),
            ^^^^^^^^^^^^^^^^^^^^
        args.timeout))
        ^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 712, in run_until_complete
    self.run_forever()
    ~~~~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 683, in run_forever
    self._run_once()
    ~~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 2012, in _run_once
    event_list = self._selector.select(timeout)
  File "/usr/lib64/python3.13/selectors.py", line 452, in select
    fd_event_list = self._selector.poll(timeout, max_ev)
KeyboardInterrupt
--- install.sh exit code: 130
--- after: e2e-l7-r102basectrlc netvm: 'e2e-l7-net'  state: Halted
--- after: /usr/bin/qvm-create-windows-qube: not installed
```

</details>

<details><summary>install.sh, Ctrl-C after the clone: this branch</summary>

```text
=== install.sh pr (d4576d3e7a9267d709640d6015f7a45f31340ca100e05c9888b2ba00f59398fc) mode=ctrlc resources qube=e2e-l7-r102prctrlc 2026-12-12T16:11:11Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: /usr/bin/qvm-create-windows-qube: ls: cannot access '/usr/bin/qvm-create-windows-qube': No such file or directory
--- dom0# RESOURCES_QUBE=e2e-l7-r102prctrlc bash install.sh e2e-l7-net
[i] Qubes Windows Tools is already installed in Dom0. Skipping download...
[i] Creating e2e-l7-r102prctrlc...
[i] Increasing storage capacity of e2e-l7-r102prctrlc...
[i] Temporarily enabling networking of e2e-l7-r102prctrlc with e2e-l7-net...
qvm-check: None of qubes: running
[i] Starting e2e-l7-tpl...
[i] Installing package dependencies on e2e-l7-tpl...
Updating and loading repositories:
Repositories loaded.
Package "genisoimage-1.1.11-63.fc44.x86_64" is already installed.
Package "datefudge-1.27-5.fc44.x86_64" is already installed.
Package "dash-0.5.13.6-1.fc44.x86_64" is already installed.

Nothing to do.
[i] Shutting down e2e-l7-tpl...
[i] Starting e2e-l7-r102prctrlc...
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
gpg: Signature made Fri Dec 11 12:46:12 2026 UTC
gpg:                using RSA key 0064428F455451B3EBE78A7F063938BA42CFA724
gpg: Good signature from "Marek Marczykowski-Górecki (Qubes OS signing key) <marmarek@invisiblethingslab.com>" [unknown]
gpg: WARNING: This key is not certified with a trusted signature!
gpg:          There is no indication that the signature belongs to the owner.
Primary key fingerprint: 0064 428F 4554 51B3 EBE7  8A7F 0639 38BA 42CF A724
[i] Remember to download the desired version(s) of Windows using Mido in the e2e-l7-r102prctrlc qube...
Mido - The Secure Microsoft Windows Downloader

Usage: /home/user/qvm-create-windows-qube/windows/isos/mido.sh <windows_media>...

Download specified list of Windows media.

Specify "all", or one or more of the following Windows media:
  win7x64-ultimate
  win81x64
  win10x64
  win11x64
  win81x64-enterprise-eval
  win10x64-enterprise-eval
  win11x64-enterprise-eval
  win10x64-enterprise-ltsc-eval (most secure)
  win2008r2
  win2012r2-eval
  win2016-eval
  win2019-eval
  win2022-eval

Each ISO download takes between 3 - 7 GiBs (average: 5 GiBs).

Updates
-------
All the downloads provided here are the most up-to-date releases that Microsoft 
provides. This is ensured by programmatically checking Microsoft's official 
download pages to get the latest download link. In other cases, the Windows 
version in question is no longer supported by Microsoft meaning a direct 
download link (stored in Mido) will always point to the most up-to-date release.

Remember to update Windows to the latest patch level after installation.

Overuse
-------
Newer consumer versions of Windows including win81x64, win10x64, and win11x64 
are downloaded through Microsoft's gated download web interface. Do not overuse 
this interface. Microsoft may be quick to do ~24 hour IP address bans after 
only a few download requests (especially if they are done in quick succession). 
Being temporarily banned from one of these downloads (e.g. win11x64) doesn't 
cause you to be banned from any of the other downloads provided through this 
interface.

Privacy Preserving Technologies
-------------------------------
The aforementioned Microsoft gated download web interface is currently blocking 
Tor (and similar technologies). They say this is to prevent people in 
restricted regions from downloading certain Windows media they shouldn't have 
access to. This is fine by most standards because Tor is too slow for large 
downloads anyway and we have checksum verification for security.

Language
--------
All the downloads provided here are for English (United States). This helps to 
great simplify maintenance and minimize the user's fingerprint. If another 
language is desired then that can easily be configured in Windows once it's 
installed.

Architecture
------------
All the downloads provided here are for x86-64 (x64). This is the only 
architecture Microsoft ships Windows Server in. Also, the only architecture 
Qubes OS supports.
[i] Shutting down e2e-l7-r102prctrlc...
--- 16:11:39 sending SIGINT to the install.sh process group (as Ctrl-C in a terminal does)
Traceback (most recent call last):
  File "/usr/bin/qvm-shutdown", line 5, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py", line 113, in main
    loop.run_until_complete(asyncio.wait_for(
    ~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^
        qubesadmin.events.utils.wait_for_domain_shutdown(
        ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
            this_round_domains),
            ^^^^^^^^^^^^^^^^^^^^
        args.timeout))
        ^^^^^^^^^^^^^^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 712, in run_until_complete
    self.run_forever()
    ~~~~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 683, in run_forever
    self._run_once()
    ~~~~~~~~~~~~~~^^
  File "/usr/lib64/python3.13/asyncio/base_events.py", line 2012, in _run_once
    event_list = self._selector.select(timeout)
  File "/usr/lib64/python3.13/selectors.py", line 452, in select
    fd_event_list = self._selector.poll(timeout, max_ev)
KeyboardInterrupt
--- install.sh exit code: 130
--- after: e2e-l7-r102prctrlc netvm: ''  state: Halted
--- after: /usr/bin/qvm-create-windows-qube: not installed
```

</details>

<details><summary>qvm-create-windows-qube, error after the policy is written: main</summary>

```text
=== qvm-create-windows-qube base error path (edda09bee06a10244a9429f872f4252650bd44cf6f88e31fc43d5ab42d50cf01) 2026-12-12T18:29:12Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: 0 qvm-create-windows-qube policy files in /etc/qubes/policy.d
--- in e2e-l7-winmgmt: mv ~/qvm-create-windows-qube/post ~/qvm-create-windows-qube/post.l7b-off (makes the copy step fail)
LICENSE
README.md
install.sh
logo.png
maintainers.asc
post.l7b-off
qvm-create-windows-qube
tools
windows
--- dom0 (as user)$ RESOURCES_QUBE=e2e-l7-winmgmt qvm-create-windows-qube -o -y -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml e2e-l7-c102ebase
[i] Preparing Windows media for automatic installation...
[i] Starting creation of e2e-l7-c102ebase
[i] Starting first part of Windows installation process...
[i] Starting second part of Windows installation process...
[i] Preparing Qubes Windows Tools for automatic installation...
[i] Installing Qubes Windows Tools...
[!] An unexpected error has occurred! Exiting...
--- script exit code: 1
--- after: qvm-create-windows-qube policy files in /etc/qubes/policy.d:
-rw-r--r-- 1 root root    72 Dec 12 18:52 25-qvm-create-windows-qube-1665730.policy
    /etc/qubes/policy.d/25-qvm-create-windows-qube-1665730.policy: qubes.Filecopy        *           e2e-l7-winmgmt e2e-l7-c102ebase allow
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
--- restored post/, removed qube e2e-l7-c102ebase; done 18:52:28
```

</details>

<details><summary>qvm-create-windows-qube, error after the policy is written: this branch</summary>

```text
=== qvm-create-windows-qube pr error path (de48bd6fc707d0413d325dff598cd813c0c7abb79a43e232881c242efbcbf90a) 2026-12-12T18:52:28Z boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da
--- before: 0 qvm-create-windows-qube policy files in /etc/qubes/policy.d
--- in e2e-l7-winmgmt: mv ~/qvm-create-windows-qube/post ~/qvm-create-windows-qube/post.l7b-off (makes the copy step fail)
LICENSE
README.md
install.sh
logo.png
maintainers.asc
post.l7b-off
qvm-create-windows-qube
tools
windows
--- dom0 (as user)$ RESOURCES_QUBE=e2e-l7-winmgmt qvm-create-windows-qube -o -y -i win11x64-enterprise-eval.iso -a win11x64-enterprise-eval.xml e2e-l7-c102epr
[i] Preparing Windows media for automatic installation...
[i] Starting creation of e2e-l7-c102epr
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
--- restored post/, removed qube e2e-l7-c102epr; done 19:15:07
```

</details>
