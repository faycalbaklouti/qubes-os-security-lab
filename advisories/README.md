# Advisories

> **Second review pass (30 November 2026):** no finding meets the bar for a Qubes Security Bulletin. The seven pages that were in [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/README.md) are now in [`02-outside-threat-model-worth-fixing/`](02-outside-threat-model-worth-fixing/), ranked again with the pages already there, and each opens with its decision. The first folder's [README](01-in-qubes-threat-model-qsb/README.md) says where each one went. Live VPN guide results are in [`03-community-vpn-guides-leaks/`](03-community-vpn-guides-leaks/). Ranked summary: the [main README](../README.md).

The findings are sorted into three folders by how they relate to the Qubes threat model. Inside each folder, file names start with a rank and a severity, so the most serious item is listed first.

New here? Read the first pages of the second folder (sorted most important first), then [WORKAROUNDS.md](WORKAROUNDS.md) to test your own system.

## 1. Inside the Qubes threat model

Folder: [`01-in-qubes-threat-model-qsb/`](01-in-qubes-threat-model-qsb/README.md)

Only issues where one qube can affect another qube or dom0 in a common Qubes 4.3 setup, and which held up when a hostile reviewer tried to refute them. These are the candidates for a Qubes Security Bulletin. None of them is an official bulletin.

As of 30 November 2026 this folder holds no advisories. Its [README](01-in-qubes-threat-model-qsb/README.md) lists where each former page went.

## 2. Outside the threat model, still worth fixing

Folder: [`02-outside-threat-model-worth-fixing/`](02-outside-threat-model-worth-fixing/)

Real bugs that are not bulletin material: they stay inside one qube, need the dom0 user to make a mistake, need a feature that is off by default, or only affect reliability. Each page has a line saying why. Pages 01 to 07 were in the first folder until the second review pass.

| File | In one sentence |
|---|---|
| [01 `qubes.StartApp` and preloaded disposables](02-outside-threat-model-worth-fixing/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md) | Disposables preloaded before you tighten their template's firewall keep the old rules (shown live), and the `qubes.StartApp` check fails for app IDs over 37 characters |
| [02 Paranoid restore and `net.fake-ip`](02-outside-threat-model-worth-fixing/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md) | A paranoid restore keeps some settings and a management tag, and `net.fake-ip` values are not validated; not shown live |
| [03 Firstboot, Whonix and Kicksecure, dom0 fixes](02-outside-threat-model-worth-fixing/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md) | The firstboot USB-keyboard choice is ignored, plus items that need dom0 actions; the U2F policy claim is retracted |
| [04 Clipboard](02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md) | A qube you once copied from can later refill the clipboard for the next paste; shown only in a test harness |
| [05 Firewall stop and restart](02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md) | Stopping or restarting `qubes-firewall` lets blocked qubes reach the network (shown live); it needs root in the firewall qube |
| [06 qmemman and QubesDB](02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) | A bad memory value stops dom0 memory balancing, and the QubesDB daemon has no size limits; availability only |
| [07 Split-GPG](02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md) | A client qube can change the vault's stored trust data or hit a header bug; both limited, neither shown live |
| [08 Xen fixes](02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md) | Bugs in Xen 4.19.6-6 and its dom0 tools: five in non-default or dom0-only paths, one unreachable, one unverified, one retracted |
| [09 GUI agent](02-outside-threat-model-worth-fixing/09-LOW-gui-agent-in-qube-memory-safety.md) | An app inside a qube can corrupt memory in that qube's root-owned display helper |
| [10 dom0 stability](02-outside-threat-model-worth-fixing/10-LOW-dom0-libvirt-kernel-stubdom-stability.md) | A dom0 panic on suspend with a half-initialised PCI device, and two parsing bugs |
| [11 dom0 `qubesd`](02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md) | A bad name or control character can stop `qubesd` from starting or saving |
| [12 Backup and tools](02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md) | Backup restore, disk tools and Salt updates report errors as success |
| [13 U2F and USB](02-outside-threat-model-worth-fixing/13-LOW-u2f-proxy-and-usb-proxy.md) | A "disable" switch that is ignored, and robustness bugs |
| [14 Split-GPG2](02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md) | Small gaps in what Split-GPG2 and the signing helper accept |
| [15 Whonix](02-outside-threat-model-worth-fixing/15-LOW-whonix-wrong-netvm-safety-rails.md) | Safety rails against connecting an anonymous qube to the wrong network |
| [16 qrexec](02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md) | An interrupted policy save can block all inter-qube calls |
| [17 QubesDB](02-outside-threat-model-worth-fixing/17-INFO-qubesdb-daemon-cleanup.md) | Two claims refuted, a few clean-ups kept |

## 3. Community VPN guides

Folder: [`03-community-vpn-guides-leaks/`](03-community-vpn-guides-leaks/)

A reading of popular Qubes Forum guides for VPN, DNS and proxy qubes. These are not bugs in Qubes. They are gaps between what a guide sets up and what a reader may assume it protects.

| File | In one sentence |
|---|---|
| [01 Four core VPN guides](03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) | What each of four widely used guides does, and where it can leak |
| [02 Guides ranked by views](03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md) | 15 guides ranked by views: 2 confirmed live in the second pass (#35168, #19141), 2 more re-reviewed (#38632, not tested live; #19061, retracted), and 11 not re-reviewed in the second pass (source reading only) |

The `HIGH` in these two file names is the rating of guide #35168, whose leak was confirmed live in the second pass (trace 05).

## Workarounds and self-tests

[WORKAROUNDS.md](WORKAROUNDS.md) is written for users. For each issue: a test you can run, a workaround, and a check that it worked.

## How to read an advisory

Every advisory starts with a note from the second review pass, then a small table. On pages 01 to 03 of folder 02 that table is under "Status after the second review pass", and their first-pass text follows under a "superseded" heading.

- **Severity** after review, not as first filed.
- **Qubes threat model** or **Why this is not a security bulletin**: where the issue sits and why.
- **How it was proven:** live on the Qubes 4.3.2 lab, in a test build of the source, or by reading source only.
- **Hostile review** or **Reviews:** which reviews covered it. The second-pass decision for each claim is in the [second-pass ledger](../verification/adversarial-review/07-second-pass-hostile-review.md).
- **Fix:** the patch, and whether review left points open on it.

Short labels such as `F1` or `M2` appear in the reviews and in the archived first-pass notes under [`audit/`](../audit/README.md). The advisories use plain titles instead and give file and line references in a "Technical details" section at the end.
