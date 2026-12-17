# Audit notes: the most-viewed Qubes Forum guides that change dom0, Xen, the stubdomain or qrexec policy (13 December 2026)

Three of the ten guides have problems. None qualifies as a security issue under the Qubes OS threat model. The RPM Fusion section of the Nvidia driver guide omits a warning: installing packages built in an app qube gives whoever controls that qube control of dom0. The Salt beginner's guide writes the sys-backup firewall rules straight into a file, which can leave sys-backup unrestricted until the next reboot. The stubdomain patch the CUDA passthrough guide links stops every HVM from starting on Qubes OS 4.3.2.

The audit reproduced all three problems in a private Qubes OS 4.3.2 lab on 13 December. Nobody checked its results independently. The logs were lost. Results come from the reports written that day (see Records). The checked steps in the other seven guides held up. Only the CUDA guide still points to a stubdomain change.

Nobody posted to the forum or contacted the authors. The user decides whether to notify them.

## Findings

| What breaks | Verdict | Tag | Where it went | Record |
|---|---|---|---|---|
| The RPM Fusion section of the Nvidia driver guide ([topic 18987][g18987]) has the reader build the driver packages in an app qube and install them in dom0. dom0 installs the local files without a signature, and their install scripts run as root. The section doesn't say that whoever controls the build qube then controls dom0. | reproduced with a benign stand-in package; documentation gap, no attacker shown | `bug:mid` | this tracker | [proof][p01] |
| Section 3.4 of the Salt beginner's guide ([topic 20126][g20126]) writes the firewall rules of sys-backup into `firewall.xml` with a Salt file state. If sys-backup ran earlier, as in section 3.3, qubesd keeps its allow-all rules until both restart. `qvm-firewall --reload` doesn't help. | reproduced in six flows; a guide error, not a Qubes bug | `bug:low` | this tracker | [proof][p02] |
| The CUDA passthrough guide ([topic 9515][g9515]) sends readers to a Qubes-Community stubdomain patch. On 4.3.2 the patched stubdomain panics before QEMU starts, so no HVM starts, sys-net and sys-usb included.  | reproduced; reliability only | `bug:low` | this tracker | [proof][p03] |

The tags are estimates. Nothing was filed, so no separate priority review ran.

## Why none is a security issue

- The Nvidia guide. Copying a file into dom0 and installing it as root is the user's own trust decision, and the Qubes OS documentation warns about it in general.  The RPM Fusion section omits the warning, but the "Manual installation" section further down does give that warning. Priority is mid because control of dom0 is at stake and the guide has 18,367 views. The kind isn't sec, because no boundary is crossed without the install command the reader runs.
- The Salt guide. No attacker is needed. sys-backup keeps the allow-all rules every new qube has. The promised restriction takes effect only at the next reboot. qubesd behaves as designed: it doesn't watch the rules file, and the supported ways to set rules apply at once (the `qvm-firewall` tool, the Admin API and the Salt firewall state).
- The CUDA guide. Availability only, and the user applies the patch. Qubes OS doesn't count a denial of service as a security issue.

## Observations that are not findings

| Guide | What was observed | Why it isn't a finding | Record |
|---|---|---|---|
| Nvidia driver ([18987][g18987]) | The guide shows `GRUB_CMDLINE_LINUX` as one whole value. Taken literally on 4.3.2, the generated kernel line loses the LUKS and LVM options but keeps `rd.qubes.hide_all_usb`, because the installer appends that on its own line. | What it drops affects booting, not isolation. Booting with the shortened line wasn't tested. | [checks][p00] |
| Gaming HVM ([19000][g19000]) | The automation script the guide links computes `rd.qubes.hide_pci=01.0` from a device shown as `00:01.0`. The shipped resolver rejects that value, so no device is hidden or attached. | A bug in a third-party script that fails closed: nothing is exposed, and the guide tells readers to read that code first. | [checks][p00] |
| CUDA passthrough ([9515][g9515]) | `permissive=True` renders as `writeFiltering="no"` on that one device in the libvirt XML. The guide's misspelled `no_strict_reset` is accepted and ignored. | The option is documented and scoped to the one device. | [proof][p03] |
| Salt beginner's guide ([20126][g20126]) | The backup passphrase and the cloud password live in a Salt state file. `qubesctl` copies all of `/srv` into each management disposable, so they leave dom0. | A management disposable already runs commands as root in the qubes it manages, so this is hygiene, not an escalation. | [checks][p00] |
| RAM-based qubes ([21532][g21532]) | The script leaves dom0 swap off. The qube's disk writes use dom0 RAM until the tmpfs fills (1,018 MiB in the lab), then fail inside the qube. | Availability only, and the guide says the script isn't an anti-forensic tool. | [checks][p00] |
| Waydroid template ([23356][g23356]) | The firewall unit of the Waydroid qube adds an inbound accept rule that changes nothing on shipped 4.3.2 templates: the base `forward` chain already accepts. | It would matter only once the uplink drop proposed for [qubes-issues#11320][i11320] ships. | [checks][p00] |
| Quality-of-life tips ([23380][g23380]) | The path unit restarted sys-usb 42 seconds after the user shut it down, so a normal shutdown no longer keeps it off. The `Type=simple` tip for the qube start unit has no effect on login time in 4.3.2, because that unit no longer orders before login. | The restart is intentional. The login tip has no effect. | [checks][p00] |

## Checked and found clean

| Guide | Result |
|---|---|
| All ten | No current method adds or changes a file in `/etc/qubes/policy.d/`, changes `GRUB_CMDLINE_XEN_DEFAULT`, or edits a libvirt template. A reply in topic 23380 proposed `smt=on`; the wiki owner declined it for security reasons, and it isn't in the guide. |
| Installing software ([9991][g9991]) | No dom0, Xen, stubdomain or policy step. The methods match the Qubes documentation they link. |
| Flatpak in templates ([20984][g20984]) | Template only. The post-install hook upgrades flatpaks only in a template, and the menu sync goes through the stock sanitising path in dom0. |
| Gaming HVM ([19000][g19000]) | `rd.qubes.hide_pci` is appended to the existing kernel line, and the shipped pciback script validates the list. The two PCI options are optional, scoped to the one device, and the guide links the Qubes PCI security page. |
| VirtualGL passthrough ([20265][g20265]) | The only dom0 step is the same `rd.qubes.hide_pci` mechanism. VirtualGL goes into a dedicated GPU template. |
| Nvidia driver ([18987][g18987]), other steps | `qubes-dom0-update kernel-latest` installs a signed Qubes package. The manual route warns about untrusted files in dom0. |
| Waydroid template ([23356][g23356]), dom0 part | Standard admin commands and the signed `grub2-xen-pvh` package. The supply chain of the template (GitHub `master`, PyPI, the Waydroid images) is a trust decision inside that template. |
| Quality-of-life tips ([23380][g23380]), hotkey scripts | They read the qube name from a window property set by dom0's GUI daemon, so a qube can't redirect them to another qube. The network toggle asks before it grants network. |
| RAM-based qubes ([21532][g21532]) | No isolation change. The RAM qube is a clone of the disposable template with no net qube by default and a read-only root volume. |
| Salt beginner's guide ([20126][g20126]), other steps | The Wyng copy into dom0 carries the guide's own warning. Its backup design inherits the archive swap described in [advisory 55][adv55]; that part was read, not run. |
| CUDA passthrough ([9515][g9515]), other steps | Running the GUI session as root stays inside that standalone qube. |

## Not covered

- No real GPU. The large-BAR case behind the stubdomain patch, the two PCI options beyond the libvirt XML, and the VirtualGL steps were not run.
- Booting dom0 with the whole-value GRUB line of the Nvidia guide, and the USB-stick transfer it suggests. The lab virtual machine has no USB controller.
- The Waydroid rule ran on an emulated bridge, not a real Android image.
- The Salt automation linked from the gaming guide, and how Wyng behaves in the setup of the Salt guide.
- Bare metal, and a run without KSM. No result here depends on timing or memory accounting.

## What was audited, and how

Ten guides from the 25 most-viewed topics of the forum's guides category on 13 December 2026. The other guides in that range have their own pages in this tracker. Those are the VPN and net qube guides, the MAC address and Whonix pointer guides, the audio qube guide, the Kali template, the arkenfox, dark mode and archlinux-minimal guides, and the live mode guide. The VirtualBox guide wasn't part of this audit. The review covered each first post, later posts the author marks as current, and linked instructions: the gaming guide's automation script, the CUDA guide's Qubes-Community page and the Flatpak guide's linked article.

| Guide | Views | First post last edited |
|---|---|---|
| [Create a Gaming HVM][g19000] (19000) | 49,733 | 2026-09-25 |
| [Installing Software in Qubes (all methods)][g9991] (9991) | 30,272 | 2026-04-24 |
| [Seamless GPU passthrough on Qubes OS with VirtualGL][g20265] (20265) | 20,927 | 2024-12-09 |
| [Nvidia proprietary driver installation][g18987] (18987) | 18,367 | 2023-08-15 |
| [Waydroid template][g23356] (23356) | 17,818 | 2026-08-18 |
| [Qubes Salt Beginner's Guide][g20126] (20126) | 16,687 | 2026-04-25 |
| [Really disposable (RAM based) qubes][g21532] (21532) | 13,435 | 2026-07-22 |
| [NVIDIA GPU passthrough into Linux HVMs for CUDA applications][g9515] (9515) | 13,349 | 2023-09-12 |
| [Quick Quality-of-Life Improvements][g23380] (23380) | 12,858 | 2026-07-02 |
| [Flatpak integration in Qubes OS templates][g20984] (20984) | 12,690 | 2023-09-18 |

| Component | Version |
|---|---|
| Qubes OS | 4.3.2 in a KVM virtual machine, KSM on at the host |
| dom0 | kernel 6.18.64-1, Xen 4.19.6, qubes-core-dom0 4.3.53, qubes-core-dom0-linux 4.3.26, qubes-core-admin-client 4.3.36 |
| Stubdomain | xen-hvm-stubdom-linux 4.3.4 |
| Salt | qubes-mgmt-salt 4.2.4, qubes-mgmt-salt-dom0-qvm 4.3.8, qubes-mgmt-salt-dom0-virtual-machines 4.3.19 |
| Package tools in dom0 | dnf5 version <version>, rpm 4.20.1 |
| Templates | fedora-44-xfce, debian-13-xfce (qubes-core-agent-networking 4.3.48) |

Claims about shipped behaviour cite the code as installed in the dom0 of the lab, which `rpm -V` reported unchanged apart from Python caches, and clean upstream checkouts with no local commits. The [checks record][p00] lists the lab's nondefault settings. None affects the three findings. The audit didn't check whether dom0 had the latest `security-testing` packages.

## Records

Each proof folder contains the scripts and surviving small output files. The lab was removed when the audit ended on 13 December. The host holding the log copies was rebuilt on 16 December, before this page was written. All quoted results come from the 13 December reports based on those logs. Each proof page gives the steps and expected output for checking the results on Qubes OS 4.3.2.

## Reports to the projects

None. Forum guides have no issue tracker, the forum account belongs to the user, and the agents never post there. Only this tracker carries the findings and observations. There is nothing to report to Qubes OS: the behaviour of qubesd behind the Salt finding is its documented design, and the stubdomain RAM limit was fixed upstream in [qubes-issues#4321][i4321] in January 2024.

[p01]: ../../proofs/forum__18987__nvidia-driver-rpmfusion-dom0-install/README.md
[p02]: ../../proofs/forum__20126__salt-sys-backup-firewall-xml/README.md
[p03]: ../../proofs/forum__9515__cuda-stubdomain-patch-r41/README.md
[p00]: ../../proofs/forum__guides__top10-dom0-xen-policy-checks/README.md
[adv55]: ../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md
[g19000]: https://forum.qubes-os.org/t/19000
[g9991]: https://forum.qubes-os.org/t/9991
[g20265]: https://forum.qubes-os.org/t/20265
[g18987]: https://forum.qubes-os.org/t/18987
[g23356]: https://forum.qubes-os.org/t/23356
[g20126]: https://forum.qubes-os.org/t/20126
[g21532]: https://forum.qubes-os.org/t/21532
[g9515]: https://forum.qubes-os.org/t/9515
[g23380]: https://forum.qubes-os.org/t/23380
[g20984]: https://forum.qubes-os.org/t/20984
[i11320]: https://github.com/QubesOS/qubes-issues/issues/11320
[i4321]: https://github.com/QubesOS/qubes-issues/issues/4321

Models used: finding, lab reproduction and the reports of 13 December by Claude Opus 5.5, no independent verification, this page and the proof pages by Claude Fable 5.1, text review by MODELS_REVIEW.

Written with AI assistance.
