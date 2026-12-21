### Qubes OS release

R4.3, tested with `qubes-windows-tools` 4.3.0-1 from `current-testing`. I didn't test 4.2.2-1, the version in `current`.

### Brief summary

A compromised qube can receive memory of a Windows qube when it provides a block device to that qube. An example is `sys-usb` with a USB drive. The storage qube controls the `sector-size` node in its own XenStore backend directory, and it can change that value while the disk is connected. The leak only affects an opt-in Windows qube with Qubes Windows Tools that has a block device attached from a qube other than dom0. Windows qubes aren't created by default, and a Windows qube's own disks are backed by dom0. I tested on bare-metal Qubes OS 4.3.2 with a Windows 11 qube. Raising `sector-size` from 512 to 4096 made one 4 KiB write deliver 32 KiB to the storage qube. That was seven extra pages of Windows memory, and one of them came from another process's marked buffer. A reference change to the driver stopped the leak.

### Steps to reproduce

1. Attach a disk from another qube to a Windows 11 qube running Qubes Windows Tools 4.3.0-1, for example with `qvm-block attach`.
2. While the disk is connected, change `sector-size` in the storage qube's backend directory from 512 to 4096.
3. Write 4 KiB to the disk from Windows.
4. Compare what the storage qube receives with what Windows wrote.

The proof page has the setup and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xenvbd__live-sector-size-memory-leak/README.md

### Expected behavior

The storage qube receives only the 4 KiB that Windows wrote.

### Actual behavior

The storage qube receives 32 KiB, which includes seven pages of unrelated Windows memory.

### Additional information

The driver re-reads `sector-size` in `FrontendReadDiskInfo()` while the disk is connected and sizes requests from the new value.

Upstream hasn't fixed it yet. On 21 Dec, `xenvbd` master was still at `df4cd2c55715` (11 Nov). I reported it publicly on win-pv-devel on 16 Dec (msg00083), not to security@xenproject.org. Nobody has replied. Xen's `SUPPORT.md` says the Windows frontend trusts its backend, so Xen doesn't treat this kind of bug as a security vulnerability. A fixed driver can ship before 4.3.0-1 reaches `current`.

I only tested 64-bit Windows 11 with 4.3.0-1. The 4.2.2-1 package in `current` uses an older driver commit, `054c2e534d01`, which also re-reads the sector size while the disk is connected. Whether it leaks memory the same way is unknown. The R4.4 development branch pins the same `xenvbd` as 4.3.0-1.

Workaround: until a fixed driver ships, don't attach block devices from less trusted qubes such as `sys-usb` to Windows qubes running Qubes Windows Tools.

Advisory: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/advisories/02-outside-threat-model-worth-fixing/67-MEDIUM-OPTIN-xenvbd-live-sector-size-change-leaks-windows-qube-memory.md
Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xenvbd__live-sector-size-memory-leak/README.md

Written with AI assistance: AI agents ran the tests and checked the upstream status on 21 Dec 2026, and Claude Opus 5.5 wrote this text, reviewed by GPT 6.3 Astra.
