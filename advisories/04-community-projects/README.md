# Security findings in community projects

These findings affect third-party and community projects that run on Qubes OS, not Qubes OS itself, and their ratings follow each project's own trust model. No page here is a Qubes Security Bulletin. Each page names the attacker and the boundary of the project that is crossed. Each page also says what was shown, how to check your own system and what the fix state is.

> This audit used third-party AI services. Material shared with them and published here cannot be treated as confidential. See [SECURITY.md](../../SECURITY.md).

The rating in a file name is this tracker's own. A finding is listed here only if it is a security issue under the trust model of its own project. Other findings go on the notes page of their audit, such as the [qubes-mcp audit notes](../../docs/audits/exp-u43-2026-12-14.md).

Three of the pages are about [qubes-mcp](https://github.com/alex-schose/qubes-mcp), version 1.2.0.

| What breaks, and how it was shown | Advisory and fix state |
|---|---|
| Until updated, qubes of the first two drops of the community OpenBSD 8.0 template lack OpenBSD's fix for a DNS resolver overflow, and nothing prompts the update. A malicious net qube can try to exploit it. Both drops ran live on virtualized Qubes OS 4.3.2. | [01-MEDIUM: OpenBSD template errata][a01]<br>Reported as [qubes-bsd-guests#1][bsd1] on 15 December 2026, no reply yet. Drop 2.2 untested. |
| A compromised hub agent can clone a project lead and open the firewall of the clone, on the net qube of the lead. Shown live on two bare-metal Qubes OS 4.3.2 systems, with no packet sent. | [02-LOW: qubes-mcp, clone of a project lead][a02]<br>Reported as [qubes-mcp#2][qubes-mcp-2] on 17 December 2026, no reply yet. |
| A compromised hub or project lead can make dom0 re-tint existing PNG files, including menu icons of qubes outside AI space. Shown live on two bare-metal Qubes OS 4.3.2 systems. | [03-LOW: qubes-mcp, menu entries with a path][a03]<br>Reported as [qubes-mcp#3][qubes-mcp-3] on 17 December 2026, no reply yet. |
| A compromised agent can test which qube names exist, with no dialog for a wrong guess. Shown live on bare-metal Qubes OS 4.3.2. | [04-LOW: qubes-mcp, qube name probes][a04]<br>Reported as [qubes-mcp#4][qubes-mcp-4] on 17 December 2026, no reply yet. |
| Someone who can write the firmware flash of a coreboot machine with SeaBIOS, but not its bootblock, can add a payload that runs before the operating system without being measured into the TPM. In QEMU with swtpm, all 24 SHA-256 PCRs matched the boot without the payload. | [05-LOW: SeaBIOS, unmeasured payloads][a05]<br>Reported to the SeaBIOS list on 17 December 2026, no reply yet. |
| In a non-default setup, a listed RemoteVM caller can run Exec and FileCopy on any RemoteVM without the dom0 prompt, by calling the relay's gRPC transport directly. Shown live on bare-metal Qubes OS 4.3.2. | [06-MEDIUM: qubes-salt-config, calls to the relay][a06]<br>Rated low; the file name keeps the earlier rating. Reported as [qubes-salt-config#98][salt-98] on 17 December 2026, no reply yet. |
| A `remote-work` qube can send any qrexec service to any RemoteVM over the relay's SSH transport, without the dom0 prompt. Shown live on bare-metal Qubes OS 4.3.2, up to the transport. | [07-LOW: qubes-air, calls over SSH][a07]<br>Reported as [qubes-air#123][qubes-air-123] on 17 December 2026, no reply yet. |
| A compromised UpdateVM can make upstream fwupd's Qubes tools in dom0 accept forged firmware metadata without a signature, so `update-heads` stages a ROM of its choice. The package that Qubes OS 4.3.2 ships refuses it. Shown in a Qubes OS 4.3.2 virtual machine. | [08-LOW: fwupd, unsigned firmware metadata][a08]<br>Fix sent as [fwupd#11617][fwupd-11617] on 17 December 2026. A maintainer replied. |
| An unsigned file on `/boot` makes Heads report a package update instead of its tamper warning after an offline change to the boot partition. Shown with Heads `ca3541e` booting Qubes OS 4.3.2 in QEMU with swtpm. | [09-LOW: Heads, softened tamper warning][a09]<br>Tracked upstream since February 2024 as [linuxboot/heads#1600][heads-1600], still open. |
| A USB device with storage and keyboard functions is attached whole to `sd-devices`, where its keyboard can log in and get root. Shown with an emulated device in a test lab, and the attach and a key event on a full install. | [10-MEDIUM: SecureDrop Workstation, USB keyboard][a10]<br>Reported privately to SecureDrop on 17 December 2026, no reply yet. |
| A guest with the amdgpu native context can make virglrenderer unmap or overwrite memory of its VMM. Qubes OS isn't affected. Shown in a harness on virglrenderer 1.3.0 and `main`, with the drivers mocked. Nothing ran on an AMD GPU. | [11-MEDIUM: virglrenderer, amdgpu blob size][a11]<br>RFC patch mailed on 16 December 2026, no reply yet. |

The fix states were checked on 18 December 2026, and those on GitHub again on 19 December.

[bsd1]: https://github.com/Nio692001/qubes-bsd-guests/issues/1
[a01]: 01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md
[a02]: 02-LOW-qubes-mcp-lead-firewall-bypass-by-clone.md
[qubes-mcp-2]: https://github.com/alex-schose/qubes-mcp/issues/2
[a03]: 03-LOW-qubes-mcp-menu-items-dom0-png-retint.md
[qubes-mcp-3]: https://github.com/alex-schose/qubes-mcp/issues/3
[a04]: 04-LOW-qubes-mcp-qube-name-probes.md
[qubes-mcp-4]: https://github.com/alex-schose/qubes-mcp/issues/4
[a05]: 05-LOW-seabios-cbfs-payloads-run-unmeasured.md
[a06]: 06-MEDIUM-qubes-salt-config-grpc-direct-calls.md
[salt-98]: https://github.com/slchris/qubes-salt-config/issues/98
[a07]: 07-LOW-qubes-air-ssh-direct-calls.md
[qubes-air-123]: https://github.com/slchris/qubes-air/issues/123
[a08]: 08-LOW-fwupd-contrib-qubes-update-heads-unsigned-metadata.md
[fwupd-11617]: https://github.com/fwupd/fwupd/pull/11617
[a09]: 09-LOW-heads-unsigned-trigger-file-softens-tamper-warning.md
[heads-1600]: https://github.com/linuxboot/heads/issues/1600
[a10]: 10-MEDIUM-securedrop-workstation-usb-keyboard-root-in-sd-devices.md
[a11]: 11-MEDIUM-virglrenderer-amdgpu-gem-blob-size.md

Earlier findings in community projects are in the folder [02-outside-threat-model-worth-fixing](../02-outside-threat-model-worth-fixing/README.md) and on these pages: [Devuan template](../../docs/community-devuan-template-audit.md), [forum audio qube policy](../../docs/community-forum-audio-qube-policy-audit.md) and [qubes-core-wg](../../docs/community-qubes-core-wg-audit.md).

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Gemini 4 Neon, review by Claude Opus 5.5, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
