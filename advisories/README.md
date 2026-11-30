# Advisories

> **Second review pass (30 November 2026):** no finding meets the bar for a Qubes Security Bulletin, so nothing in [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/) stands as published: each file there opens with its decision. Live VPN guide results are in [`03-community-vpn-guides-leaks/`](03-community-vpn-guides-leaks/). Ranked summary: the [main README](../README.md).

The findings are sorted into three folders by how they relate to the Qubes threat model. Inside each folder, file names start with a rank and a severity, so the most serious item is listed first.

New here? Read the seven pages in the first folder (sorted most critical first), then [WORKAROUNDS.md](WORKAROUNDS.md) to test your own system.

## 1. Inside the Qubes threat model

Folder: [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/)

Only issues where one qube can affect another qube or dom0 in a common Qubes 4.3 setup, and which held up when a hostile reviewer tried to refute them. These are the candidates for a Qubes Security Bulletin. None of them is an official bulletin.

| File | In one sentence | How it was proven |
|---|---|---|
| [01-CRITICAL Paranoid restore & `net.fake-ip`](01-in-qubes-threat-model-qsb/01-CRITICAL-paranoid-backup-restore-and-net-fake-ip-nft-injection.md) | Untrusted `--paranoid-mode` backups can persist `backup-restore-mgmt` rights in hidden autostart PV qubes and inject `nftables` rules via dead `net.fake-ip` handlers. | **Live on Qubes 4.3.2 `dom0`** + `pytest` (`3/3 PASS`) |
| [02-HIGH `qubes.StartApp` & preload firewall](01-in-qubes-threat-model-qsb/02-HIGH-startapp-app-dispvm-sandbox-bypass-and-preload-firewall.md) | `service.app-dispvm.<app>` silently fails open for app IDs > 37 chars (`bytes == str`), and preloaded DispVMs keep stale `sys-firewall` rules/tags. | **Live on Qubes 4.3.2 `personal`** + `pytest` (`5/5 PASS`) |
| [03-HIGH Firstboot USB kbd, Whonix/U2F & `dom0`](01-in-qubes-threat-model-qsb/03-HIGH-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-u2f-policy.md) | Firstboot ignores unchecking USB keyboard trust, Whonix+Kicksecure mutually bail out, Global Config U2F grants `@anyvm` `RegisterArgument`, and Salt/template-repo isolation gaps. | Live `dom0` policy/RPM check + `pytest` (`10/10 PASS`) |
| [04-MEDIUM Split-GPG](01-in-qubes-threat-model-qsb/04-MEDIUM-split-gpg-vault-crash-and-trust-poisoning.md) | A client qube can make the key vault trust the wrong key, or crash it. | Real GnuPG test and sanitizer harness |
| [05-MEDIUM Clipboard](01-in-qubes-threat-model-qsb/05-MEDIUM-gui-daemon-stale-clipboard-injection.md) | A qube you once copied from can later plant its own text in the Qubes clipboard. | Sanitizer harness around the real source |
| [06-MEDIUM Firewall](01-in-qubes-threat-model-qsb/06-MEDIUM-qubes-firewall-stop-and-restart-ip-leak.md) | Stopping or restarting `qubes-firewall` lets blocked qubes reach the network. | **Live on Qubes 4.3.2** with packet captures + `29/29 PASS` |
| [07-MEDIUM `dom0` availability](01-in-qubes-threat-model-qsb/07-MEDIUM-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) | One qube can freeze `qmemman` or exhaust `dom0` RAM via `qubesdb-daemon`. | **`qmemman` live on Qubes 4.3.2**; QubesDB caps ASan PASS |

## 2. Outside the threat model, still worth fixing

Folder: [`02-outside-threat-model-worth-fixing/`](02-outside-threat-model-worth-fixing/)

Real bugs that are not bulletin material: they stay inside one qube, need the dom0 user to make a mistake, need a feature that is off by default, or only affect reliability. Each page has a line saying why.

| File | In one sentence |
|---|---|
| [01 Xen fixes](02-outside-threat-model-worth-fixing/01-MEDIUM-xen-hypervisor-and-toolstack-fixes.md) | Eight bugs in Xen 4.19.6-6 and its dom0 tools, fixed in one patch series |
| [02 GUI agent](02-outside-threat-model-worth-fixing/02-MEDIUM-gui-agent-in-qube-memory-safety.md) | An app inside a qube can corrupt memory in that qube's root-owned display helper |
| [03 dom0 stability](02-outside-threat-model-worth-fixing/03-MEDIUM-dom0-libvirt-kernel-stubdom-stability.md) | A dom0 panic on suspend with a half-initialised PCI device, and two parsing bugs |
| [04 dom0 `qubesd`](02-outside-threat-model-worth-fixing/04-MEDIUM-dom0-qubesd-startup-and-save-failures.md) | A bad name or control character can stop `qubesd` from starting or saving |
| [05 Backup and tools](02-outside-threat-model-worth-fixing/05-LOW-backup-restore-gpt-and-salt-update-error-handling.md) | Backup restore, disk tools and Salt updates report errors as success |
| [06 U2F and USB](02-outside-threat-model-worth-fixing/06-LOW-u2f-proxy-and-usb-proxy.md) | A "disable" switch that is ignored, and robustness bugs |
| [07 Split-GPG2](02-outside-threat-model-worth-fixing/07-LOW-split-gpg2-and-gpg-sign-filter-fixes.md) | Small gaps in what Split-GPG2 and the signing helper accept |
| [08 Whonix](02-outside-threat-model-worth-fixing/08-LOW-whonix-wrong-netvm-safety-rails.md) | Safety rails against connecting an anonymous qube to the wrong network |
| [09 qrexec](02-outside-threat-model-worth-fixing/09-LOW-qrexec-policy-and-daemon-robustness.md) | An interrupted policy save can block all inter-qube calls |
| [10 QubesDB](02-outside-threat-model-worth-fixing/10-LOW-qubesdb-daemon-cleanup.md) | Two claims refuted, a few clean-ups kept |

## 3. Community VPN guides

Folder: [`03-community-vpn-guides-leaks/`](03-community-vpn-guides-leaks/)

A reading of popular Qubes Forum guides for VPN, DNS and proxy qubes. These are not bugs in Qubes. They are gaps between what a guide sets up and what a reader may assume it protects.

| File | In one sentence |
|---|---|
| [01 Four core VPN guides](03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) | What each of four widely used guides does, and where it can leak |
| [02 Guides ranked by views](03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md) | 15 guides: 9 with a confirmed problem, 4 downgraded, 2 that are not leak bugs |

The `HIGH` in these two file names is the highest rating that survived review for any single guide, and it rests on source reading only.

## Workarounds and self-tests

[WORKAROUNDS.md](WORKAROUNDS.md) is written for users. For each issue: a test you can run, a workaround, and a check that it worked.

## How to read an advisory

Every advisory starts with the same small table:

- **Severity** after review, not as first filed.
- **Qubes threat model** or **Why this is not a security bulletin**: where the issue sits and why.
- **How it was proven:** live on the Qubes 4.3.2 lab, in a test build of the source, or by reading source only.
- **Hostile review:** which of the three reviews in [`verification/`](../verification/) covered it, and what they concluded.
- **Fix:** the patch, and whether review left points open on it.

Short labels such as `F1` or `M2` appear in the reviews and in the archived first-pass notes under [`audit/`](../audit/README.md). The advisories use plain titles instead and give file and line references in a "Technical details" section at the end.
