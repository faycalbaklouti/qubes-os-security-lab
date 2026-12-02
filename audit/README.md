# Audit notes

This folder holds the working papers behind the advisories. Start with the advisories unless you want the raw detail.

| Folder | What it is | Status |
|---|---|---|
| [`tcb/`](tcb/README.md) | Older Xen and CPU side-channel source audit, with a short summary and full report. | **Not a current all-clear:** its coverage claim was retracted, and [later live Xen testing](../traces/23-live-xen-m5-01-host-page-uaf-and-lab-assisted-dom0-rce.txt) found a bounded cross-domain page-lifetime issue. See the [second-pass review](../verification/adversarial-review/07-second-pass-hostile-review.md) for the original corrections. |
| [`phase1/`](phase1/) and [`phase2/`](phase2/) | First-pass audit notes for the Qubes components, written **before** the hostile reviews. | Archived as written. |

## Read this before opening the first-pass notes

The notes in `phase1/` and `phase2/` are kept unchanged so the path from first finding to final advisory can be followed. They are **not** the current statement of what is wrong:

- Many severity labels in them were lowered by review, and some claims were refuted.
- They use short internal labels such as `F1` or `M2`. The advisories use plain titles instead.
- Where a note and an advisory disagree, the advisory is right. Each note starts with a link to the advisory that replaced it.

| First-pass note | Reviewed advisory | What review changed |
|---|---|---|
| [`phase2/split-gpg.md`](phase2/split-gpg.md) | [Split-GPG](../advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md), [Split-GPG2 and signing helper](../advisories/02-outside-threat-model-worth-fixing/14-LOW-split-gpg2-and-gpg-sign-filter-fixes.md) | Two findings kept as threat-model issues; the rest are LOW |
| [`phase1/gui-daemon.md`](phase1/gui-daemon.md) | [Clipboard](../advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-gui-daemon-stale-clipboard-injection.md) | One finding kept; one does not apply to Qubes 4.3.2 |
| [`phase2/vpn-netvm-leaks.md`](phase2/vpn-netvm-leaks.md) | [Firewall](../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md), [four VPN guides](../advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) | HIGH reduced to MEDIUM; one IPv6 claim refuted |
| [`phase1/core-admin.md`](phase1/core-admin.md) | [dom0 denial of service](../advisories/02-outside-threat-model-worth-fixing/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md), [dom0 `qubesd`](../advisories/02-outside-threat-model-worth-fixing/11-LOW-dom0-qubesd-startup-and-save-failures.md) | One item does not apply to Qubes 4.3.2 |
| [`phase1/gui-agent.md`](phase1/gui-agent.md) | [GUI agent](../advisories/02-outside-threat-model-worth-fixing/09-LOW-gui-agent-in-qube-memory-safety.md) | HIGH reduced to MEDIUM; one claim was wrong |
| [`phase2/stubdom-virt.md`](phase2/stubdom-virt.md) | [dom0 stability](../advisories/02-outside-threat-model-worth-fixing/10-LOW-dom0-libvirt-kernel-stubdom-stability.md) | "Any host" narrowed to a specific boot option |
| [`phase1/core-agent.md`](phase1/core-agent.md), [`phase1/linux-utils.md`](phase1/linux-utils.md), [`phase2/admin-salt.md`](phase2/admin-salt.md) | [Backup, disk tools and Salt](../advisories/02-outside-threat-model-worth-fixing/12-LOW-backup-restore-gpt-and-salt-update-error-handling.md) | MEDIUM reduced to LOW |
| [`phase2/usb-u2f.md`](phase2/usb-u2f.md) | [U2F and USB proxy](../advisories/02-outside-threat-model-worth-fixing/13-LOW-u2f-proxy-and-usb-proxy.md) | MEDIUM reduced to LOW |
| [`phase2/whonix-leaks.md`](phase2/whonix-leaks.md) | [Whonix safety rails](../advisories/02-outside-threat-model-worth-fixing/15-LOW-whonix-wrong-netvm-safety-rails.md) | HIGH and "in threat model" both rejected |
| [`phase1/qrexec.md`](phase1/qrexec.md) | [qrexec](../advisories/02-outside-threat-model-worth-fixing/16-LOW-qrexec-policy-and-daemon-robustness.md) | Moved out of the threat-model folder |
| [`phase1/qubesdb.md`](phase1/qubesdb.md) | [QubesDB daemon](../advisories/02-outside-threat-model-worth-fixing/17-INFO-qubesdb-daemon-cleanup.md) | Two headline claims refuted |
| [`phase2/top-forum-netvm-guides-leaks.md`](phase2/top-forum-netvm-guides-leaks.md) | [Forum guides ranked by views](../advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md) | 3 claims refuted, 8 downgraded |

The reviews themselves are in [`verification/`](../verification/).
