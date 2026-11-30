# Qubes OS 4.3 security audit: what was found, how it was proven, how to protect yourself

This is an independent security audit of Qubes OS 4.3.2 and the current upstream source. Every finding below says how it was proven and what a hostile reviewer made of it. Nothing here is an official Qubes Security Bulletin.

## What breaks on a normal Qubes 4.3 system

Four issues fit the Qubes threat model and held up under hostile review. All four are rated MEDIUM. Most serious first.

| # | What goes wrong | How it was proven | Evidence | Read more | Fix |
|---|---|---|---|---|---|
| 1 | **Split-GPG:** a qube that may use your key vault can make the vault trust an attacker's key, or crash it. | Test against real GnuPG 2.4.4, and an AddressSanitizer harness. Confirmed by both reviewers. | [trace](traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt) · [replay](traces/02-split-gpg-stack-oob-and-trustdb-poisoning.cast) | [Advisory](advisories/01-in-qubes-threat-model-qsb/01-MEDIUM-split-gpg-vault-crash-and-trust-poisoning.md) | [patch](patches/qubes-app-linux-split-gpg.patch) |
| 2 | **Clipboard:** a qube you once copied from can later plant its own text in the Qubes clipboard, so you paste it somewhere you trust. | Sanitizer harness around the real dom0 source. The finding was confirmed from source by one reviewer. Not shown on a live desktop. | [trace](traces/03-gui-daemon-stale-clipboard-and-memory-leak.txt) · [replay](traces/03-gui-daemon-stale-clipboard-and-memory-leak.cast) | [Advisory](advisories/01-in-qubes-threat-model-qsb/02-MEDIUM-gui-daemon-stale-clipboard-injection.md) | [patch](patches/qubes-gui-daemon.patch) |
| 3 | **Firewall:** stopping or restarting `qubes-firewall` lets qubes you blocked reach the network, while dom0 still shows them as blocked. | **Live on Qubes 4.3.2** with `tcpdump`: leaked packets before the workaround, 0 packets after. Kept by review, reduced from HIGH. | [live capture](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt) · [replay](traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.cast) | [Advisory](advisories/01-in-qubes-threat-model-qsb/03-MEDIUM-qubes-firewall-stop-and-restart-ip-leak.md) | [patch](patches/qubes-core-agent-linux-firewall-leaks.patch), with open points |
| 4 | **dom0 availability:** one qube can stall dom0's memory balancing so new qubes cannot start, or make a dom0 helper process grow without limit. Denial of service only, so it may not qualify for a bulletin. | First part: error raised by the installed dom0 code **on the live lab**. Second part: source reading only, found by a reviewer. | [live trace](traces/04-qmemman-310-digit-dom0-freeze.txt) · [replay](traces/04-qmemman-310-digit-dom0-freeze.cast) | [Advisory](advisories/01-in-qubes-threat-model-qsb/04-MEDIUM-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md) | [patch](patches/qubes-core-admin.patch) for the first part; none yet for the second |

Tested system: Qubes OS 4.3.2 updated from the `current` and `security-testing` repositories (`qubes-core-dom0-4.3.53`, `qubes-core-agent-networking-4.3.48`, `xen-runtime-4.19.6-6`).

## Test your own system

**[advisories/WORKAROUNDS.md](advisories/WORKAROUNDS.md)** gives a test, a workaround and a follow-up check for each issue. No step weakens your policy.

- **Firewall leak:** a three-terminal test. `tcpdump` in `sys-net`, a packet sender in a test qube, and `systemctl stop qubes-firewall` in `sys-firewall`. Then a small systemd drop-in that closes the leak, verified live.
- **VPN qube:** the same three-terminal method to see whether DNS or traffic escapes when the tunnel drops, and a two-layer kill switch.
- **Split-GPG:** one command that reports a planted trusted key in your vault, and one that removes it. Both tested against real GnuPG.
- **Clipboard and dom0 memory manager:** version checks, safe habits and recovery steps.
- **CPU side channels:** two optional Xen boot options, for AMD Zen 1-4 and for recent Intel CPUs.

## What hostile review threw out or downgraded

The first drafts of this audit claimed more than the evidence supported. Three hostile reviews cut it down, and their reports are published unedited in [`verification/`](verification/).

- **Every Qubes finding that was first rated HIGH and went through review was reduced** to MEDIUM or lower.
- **Four advisories were moved out of the threat-model folder:** Whonix, qrexec, QubesDB and U2F. They need a dom0 mistake, stay inside one qube, or only affect the caller.
- **Five claims were refuted outright:** two claims about the QubesDB daemon, leak claims about two forum guides (VLESS and Tailscale), and an IPv6 leak claim about two other guides.
- **Two claims do not apply to Qubes 4.3.2** because the code was added later: a crash when pasting large images, and a wrong status from `qubes-dom0-update`.
- **An earlier workarounds page was rejected** as "not safe to publish": one workaround did nothing, one weakened the default policy, and several self-checks gave wrong answers. It was rewritten from scratch.
- **The reviews found defects in our own patches.** Each advisory lists what was fixed and what is still open. The firewall patch, the helper-domain patch and the GUI-agent patch all have open points.

Verdict counts: the first review gave 38 verdicts (2 refuted, 17 downgraded, 18 confirmed, 1 unverified). The third gave 41 (3 refuted, 11 downgraded, 27 confirmed). More than half of the confirmed ones carry caveats.

The latest editing pass re-ran the tests behind the four issues above and found two more things. A vault self-check could not detect the problem it was meant to find; it has been replaced by one that was tested. And one existing upstream unit test fails with the firewall patch applied; that is now documented in the advisory and still needs fixing.

## Real bugs outside the Qubes threat model

These are worth fixing upstream but are not bulletin material. Each page says why. Folder: [`advisories/02-outside-threat-model-worth-fixing/`](advisories/02-outside-threat-model-worth-fixing/).

| # | Severity | Summary | Advisory |
|---|---|---|---|
| 1 | MEDIUM | Xen 4.19.6-6: eight bugs in the hypervisor and its dom0 tools, all needing a non-default feature, dom0, or an already compromised helper domain | [Xen fixes](advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-xen-hypervisor-and-toolstack-fixes.md) |
| 2 | MEDIUM | An app inside a qube can corrupt memory in that qube's root-owned display helper | [GUI agent](advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-gui-agent-in-qube-memory-safety.md) |
| 3 | MEDIUM | dom0 can panic on suspend with a half-initialised PCI device; two dom0 parsing bugs | [dom0 stability](advisories/02-outside-threat-model-worth-fixing/03-MEDIUM-dom0-libvirt-kernel-stubdom-stability.md) |
| 4 | MEDIUM | A bad name or control character can stop `qubesd` from starting or saving | [dom0 `qubesd`](advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-dom0-qubesd-startup-and-save-failures.md) |
| 5 | LOW | Backup restore, disk tools and Salt updates report errors as success | [Backup and tools](advisories/02-outside-threat-model-worth-fixing/05-LOW-backup-restore-gpt-and-salt-update-error-handling.md) |
| 6 | LOW | A U2F "disable" switch is ignored; robustness bugs in the U2F and USB proxies | [U2F and USB](advisories/02-outside-threat-model-worth-fixing/06-LOW-u2f-proxy-and-usb-proxy.md) |
| 7 | LOW | Small gaps in what Split-GPG2 and the signing helper accept | [Split-GPG2](advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg2-and-gpg-sign-filter-fixes.md) |
| 8 | LOW | Safety rails against connecting an anonymous Whonix qube to the wrong network | [Whonix](advisories/02-outside-threat-model-worth-fixing/08-LOW-whonix-wrong-netvm-safety-rails.md) |
| 9 | LOW | An interrupted policy save can block all inter-qube calls until cleaned up | [qrexec](advisories/02-outside-threat-model-worth-fixing/09-LOW-qrexec-policy-and-daemon-robustness.md) |
| 10 | LOW | QubesDB daemon: two claims refuted, a few clean-ups kept | [QubesDB](advisories/02-outside-threat-model-worth-fixing/10-LOW-qubesdb-daemon-cleanup.md) |

## Xen 4.19.6-6 and CPU side channels

A source audit of the hypervisor Qubes ships, all 80 Qubes patches for it, the dom0 daemons and the CPU side-channel protections. Summary: [`audit/tcb/README.md`](audit/tcb/README.md) (4 full TCB reports covering Xen 4.19 + microarch, Linux Xen backends/vchan/QEMU/libvirt, all historical-QSB repos, and 100% of live `dom0` SRPMs). Full report: [`audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`](audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md).

- **No way was found for an ordinary qube to take over dom0 or Xen in a default setup.**
- **5 coding bugs and 6 side-channel gaps** were found. [`patches/qubes-vmm-xen-r4.3.patch`](patches/qubes-vmm-xen-r4.3.patch) fixes 7 of those 11, plus one more bug found while patching.
- **Checked and found sound:** 8 parts of Xen, among them the settings store, the console daemon, grant tables, event channels and the IOMMU code. Recent fixes XSA-515, XSA-523, XSA-524, XSA-525 and XSA-535 are present. VMSCAPE (CVE-2025-40300) and the hypervisor side of XSA-470 are mitigated.
- **Not fixed by the patch:** four side-channel gaps. Two have a boot option you can set today, described in [WORKAROUNDS.md](advisories/WORKAROUNDS.md#6-optional-cpu-side-channel-hardening-boot-options).
- This audit is source reading only. It was not tested on hardware and has not been through hostile review yet.
- A second source audit, of the Linux kernel's Xen drivers, the vchan library and the emulator's Xen code, is complete but not yet reviewed. It is not published here yet.

## Popular community VPN guides

15 of the most viewed Qubes Forum guides for VPN, DNS and proxy qubes were read against Qubes 4.3. The 14 with a recorded view count total 206,679 views. These are not Qubes bugs.

- Two guides keep a HIGH rating, from source reading only. Most others are MEDIUM or LOW. Two turned out not to be leak bugs at all.
- No leak from any guide was captured live.
- [Four core VPN guides in detail](advisories/03-community-vpn-guides-leaks/01-HIGH-forum-vpn-netvm-guides-leak-audit.md) · [All 15, ranked, with what each guide does and does not do](advisories/03-community-vpn-guides-leaks/02-HIGH-popular-forum-netvm-guides-ranked-by-views.md)

## How the work was checked

| Review | Reviewer | What it covered |
|---|---|---|
| [`verification/01`](verification/01-fable-5-2-adversarial-qsb-review.md) | `anthropic/claude-fable-5-2` | Every advisory then filed as a threat-model issue, the patches linked from them, and the first workarounds page |
| [`verification/02`](verification/02-gemini-4-carbon-c-boundary-review.md) | `google/gemini-4-carbon` | The C code at the boundaries between qubes and dom0, and the patches for it. It also looked for missed bugs and found the unlimited-growth problem in issue 4. |
| [`verification/03`](verification/03-fable-5-2-adversarial-did-and-vpn-review.md) | `anthropic/claude-fable-5-2` | The outside-threat-model advisories, the forum guide audit, and regressions in the patches |

The reviewers are AI models that were told to act as a hostile security reviewer and to try to refute each claim. They are not the Qubes security team.

Proof levels used in this repository:

- **Live:** shown on the running Qubes 4.3.2 lab. Only the firewall leak and the memory-manager error have this.
- **Test build:** the real source file is compiled with AddressSanitizer and UBSan, or run under pytest, and a test fails before the fix and passes after.
- **Real GnuPG:** run against the actual `gpg` program.
- **Source reading:** found by reading code and not executed.

## All patches

21 patch files for 20 repositories, in `git am` format, in [`patches/`](patches/). `qubes-core-agent-linux` has two: the firewall fix alone, and the full series. They are proposals for upstream, not finished releases. Read the advisory for each before applying it.

| Patch | Advisory |
|---|---|
| [`qubes-app-linux-split-gpg.patch`](patches/qubes-app-linux-split-gpg.patch) | [Split-GPG](advisories/01-in-qubes-threat-model-qsb/01-MEDIUM-split-gpg-vault-crash-and-trust-poisoning.md) |
| [`qubes-gui-daemon.patch`](patches/qubes-gui-daemon.patch) | [Clipboard](advisories/01-in-qubes-threat-model-qsb/02-MEDIUM-gui-daemon-stale-clipboard-injection.md) |
| [`qubes-core-agent-linux-firewall-leaks.patch`](patches/qubes-core-agent-linux-firewall-leaks.patch) | [Firewall](advisories/01-in-qubes-threat-model-qsb/03-MEDIUM-qubes-firewall-stop-and-restart-ip-leak.md) |
| [`qubes-core-admin.patch`](patches/qubes-core-admin.patch) | [dom0 availability](advisories/01-in-qubes-threat-model-qsb/04-MEDIUM-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md), [dom0 `qubesd`](advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-dom0-qubesd-startup-and-save-failures.md) |
| [`qubes-vmm-xen-r4.3.patch`](patches/qubes-vmm-xen-r4.3.patch) | [Xen fixes](advisories/02-outside-threat-model-worth-fixing/01-MEDIUM-xen-hypervisor-and-toolstack-fixes.md) |
| [`qubes-gui-agent-linux.patch`](patches/qubes-gui-agent-linux.patch) | [GUI agent](advisories/02-outside-threat-model-worth-fixing/02-MEDIUM-gui-agent-in-qube-memory-safety.md) |
| [`qubes-core-libvirt.patch`](patches/qubes-core-libvirt.patch), [`qubes-linux-kernel.patch`](patches/qubes-linux-kernel.patch), [`qubes-vmm-xen-stubdom-linux.patch`](patches/qubes-vmm-xen-stubdom-linux.patch) | [dom0 stability](advisories/02-outside-threat-model-worth-fixing/03-MEDIUM-dom0-libvirt-kernel-stubdom-stability.md) |
| [`qubes-core-admin-linux.patch`](patches/qubes-core-admin-linux.patch) | [dom0 `qubesd`](advisories/02-outside-threat-model-worth-fixing/04-MEDIUM-dom0-qubesd-startup-and-save-failures.md) |
| [`qubes-core-admin-client.patch`](patches/qubes-core-admin-client.patch), [`qubes-core-agent-linux.patch`](patches/qubes-core-agent-linux.patch), [`qubes-linux-utils.patch`](patches/qubes-linux-utils.patch), [`qubes-mgmt-salt-dom0-update.patch`](patches/qubes-mgmt-salt-dom0-update.patch) | [Backup and tools](advisories/02-outside-threat-model-worth-fixing/05-LOW-backup-restore-gpt-and-salt-update-error-handling.md) |
| [`qubes-app-u2f.patch`](patches/qubes-app-u2f.patch), [`qubes-app-linux-usb-proxy.patch`](patches/qubes-app-linux-usb-proxy.patch) | [U2F and USB](advisories/02-outside-threat-model-worth-fixing/06-LOW-u2f-proxy-and-usb-proxy.md) |
| [`qubes-app-linux-split-gpg2.patch`](patches/qubes-app-linux-split-gpg2.patch), [`qubes-app-linux-gpg-sign.patch`](patches/qubes-app-linux-gpg-sign.patch) | [Split-GPG2](advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg2-and-gpg-sign-filter-fixes.md) |
| [`qubes-core-admin-addon-whonix.patch`](patches/qubes-core-admin-addon-whonix.patch) | [Whonix](advisories/02-outside-threat-model-worth-fixing/08-LOW-whonix-wrong-netvm-safety-rails.md) |
| [`qubes-core-qrexec.patch`](patches/qubes-core-qrexec.patch) | [qrexec](advisories/02-outside-threat-model-worth-fixing/09-LOW-qrexec-policy-and-daemon-robustness.md) |
| [`qubes-core-qubesdb.patch`](patches/qubes-core-qubesdb.patch) | [QubesDB](advisories/02-outside-threat-model-worth-fixing/10-LOW-qubesdb-daemon-cleanup.md) |

The `*-evidence.md` files in the same folder hold the recorded test output for the patches.

## Repository map

| Path | What is there |
|---|---|
| [`advisories/`](advisories/README.md) | The findings, sorted by how they relate to the Qubes threat model, and the [workarounds page](advisories/WORKAROUNDS.md) |
| [`traces/`](traces/README.md) | Recorded console output and terminal replays, with a reading guide |
| [`patches/`](patches/) | Proposed fixes and their test evidence |
| `qubes-desktop-linux-manager` | [`patches/qubes-desktop-linux-manager.patch`](patches/qubes-desktop-linux-manager.patch) | Escape untrusted USB/device names in `dom0` notifications, ask-to-attach dialogs, and tray labels |
| `qubes-linux-utils` | [`patches/qubes-linux-utils.patch`](patches/qubes-linux-utils.patch) | Normalize negative errno in `qfile-unpacker` `do_exit()` and avoid `close(AT_FDCWD)` |
| `qubes-manager` | [`patches/qubes-manager.patch`](patches/qubes-manager.patch) | HTML-escape untrusted VM strings in Backup Restore & Template Manager GUIs; replace `assert` path check with `ValueError` |
| [`verification/`](verification/) | The three hostile reviews, unedited |
| [`audit/`](audit/README.md) | The Xen audit, and the archived first-pass notes |
| [`docs/aws-qubes-lab.md`](docs/aws-qubes-lab.md) | What the test lab is and what it cannot show |
| [`scripts/`](scripts/) | The scripts used to build and drive the lab |
| [`SECURITY.md`](SECURITY.md) | Disclosure policy |

## What this repository does not prove

- Only two things were shown on a running Qubes system: the firewall leak, and the memory-manager error. Everything else rests on test builds of the source, or on reading it.
- No finding was taken as far as running attacker code in dom0 or in another qube.
- The patches were tested with their own test suites. They were not installed on the live lab, and several have open review points.
- The lab is a virtual machine on Intel server hardware. It says nothing about AMD systems, real laptop hardware, or CPU side channels.
