# Kali template forum guide: a full upgrade would remove Qubes packages, and the Kali core packages enable sshd on all addresses

This run followed the guide "Creating a Kali Linux TemplateVM", [forum topic 19071](https://forum.qubes-os.org/t/19071), on a clone of the Debian 13 template. Post 4 of the topic suggests `apt full-upgrade`. A simulation of that step would remove 17 packages. Three of them are Qubes packages, among them the one that connects the template to Salt management and the one that a qube needs to download dom0 updates. Installing Kali's core packages enabled sshd, which then listened on every IPv4 and IPv6 address in an AppVM of the template. Post 8 of the topic suggests `nft flush ruleset` in the AppVM to let connections in. In the run that command removed all of the qube's firewall rules.

No security impact is claimed. These are steps of a forum guide, not code of a project. The net qube doesn't forward unsolicited connections to an AppVM by default, and no connection to sshd was tried. The removed packages are a functional problem. The [audit notes](../../docs/audits/exp-u52-2026-12-14.md) give the verdict.

The key that the guide installs no longer verifies Kali's repository. [A separate proof](../forum__19071__kali-archive-key/README.md) covers that, and this run saw the same failure in the template.

## Setup

| Item | Value |
|---|---|
| Guide | forum topic 19071, first post last edited on 15 August 2023; posts 4 and 8 are replies by other users; read again on 16 December 2026 |
| Qubes OS | 4.3.2 in a nested test machine under KVM, `qubes-core-dom0` 4.3.53-1, `qubes-core-qrexec-dom0` 4.3.15-1, on 14 December 2026 |
| KSM | on at the host that runs the test machine; no result here depends on memory or timing |
| Template | `kali-template`, a clone of `debian-13-xfce`, with Kali's `kali-rolling` sources and the Qubes repositories for `forky` |
| AppVM | `kali-app`, based on that template |
| Kali packages after the run | `kali-defaults` 2026.4.2, `kali-linux-core` 2026.4.6, `kali-system-core` 2026.4.6 |

The full upgrade ran only as a simulation (`apt-get -s`), so the template still reports Debian 13 in `os-release`. Installing the Kali packages was real.

## Results

| Step | Result | Where |
|---|---|---|
| `apt-get update` with the guide's key | `Missing key 827C8569F2518CC677FECA1AED65462EC8D5E4C5`, exit 100 | log, lines 59-64 |
| `apt-get update` with Kali's 2025 key, named with `signed-by=` | exit 0 | log, line 76 |
| `apt-get -s full-upgrade` | `1486 upgraded, 215 newly installed, 17 to remove`; the 17 include `qubes-core-agent-dom0-updates`, `qubes-mgmt-salt-vm-connector`, `qubes-vm-recommended`, `salt-common`, `salt-ssh` and `dnf` | log, lines 84-122 |
| Install `kali-linux-core` and `kali-defaults` | exit 0; five more enabled units: `ssh.service`, `sshd-keygen.service`, `regenerate-ssh-host-keys.service`, `rpcbind.socket` and `nfs-client.target` | log, line 274; `inventory/comparison.json` |
| Listening sockets in the AppVM | `0.0.0.0:22` and `[::]:22`, both `sshd` | `inventory/kali-app.json` |
| `nft flush ruleset` in the AppVM | 112 lines of rules before, none after | `inventory/comparison.json`; log, lines 312-365 |

The rules that the flush removed are the qube's own firewall. Their input chain refuses every new connection that no rule accepts:

```text
	chain input {
		type filter hook input priority filter; policy drop;
```

The PulseAudio fix of the first post had nothing to fix: the template uses `pipewire-qubes`, and the directories for Kali's PulseAudio files didn't exist.

## Check your own Kali qube

These standard commands only read state. In an AppVM, `ss -tlnp` lists the listening sockets, and `sudo nft list ruleset | wc -l` prints 0 when the qube has no firewall rules. In the template, `systemctl is-enabled ssh.service` says whether sshd is enabled. The run collected the same facts with its own inventory script.

## Not shown

- No connection to sshd was tried.
- The simulated upgrade didn't test how the removals affect Salt management or updates.
- The run didn't use unman's prebuilt Kali template, which the topic also mentions in post 9.

## Files

| File | Content |
|---|---|
| [logs/kali-template-run.log](logs/kali-template-run.log) | clone, the two key tests, the upgrade simulation, the install and the firewall flush |
| [inventory/debian-13-xfce-clone-before.json](inventory/debian-13-xfce-clone-before.json) | inventory of the fresh clone, before any change |
| [inventory/kali-template.json](inventory/kali-template.json) | inventory of the template after the install |
| [inventory/kali-app.json](inventory/kali-app.json) | inventory of the AppVM, taken before the flush |
| [inventory/comparison.json](inventory/comparison.json) | the differences between the inventories, with counts that include a Fedora 44 qube for comparison |

## Names and edits

The files replace the unique names of the run with `kali-template` and `kali-app`, and the host name with `<test-host>`. Two step titles in the log that named an internal record of this audit now say `PACKAGE INVENTORY`. Nothing else was changed.

Lines that start with `===` or `---` are labels that the test script printed before each step. So is the line in parentheses after the flush.

Models used: test runs by Gemini 4 Neon, verification by Gemini 4 Neon, review by Claude Opus 5.5, check of the forum topic on 16 December and page by Claude Opus 5.5.

Written with AI assistance.
